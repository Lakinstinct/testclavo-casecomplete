#Requires AutoHotkey v2.0
; Uniform ghost-text harness driver (casecomplete flavour).
; Args: 1=results dir 2=workspace dir
SendLevel 1
SetKeyDelay 45, 25
res := A_Args[1]
ws := A_Args[2]
log(text) => FileAppend(text "`n", res "\harness.log")

Shot(name) {
    global res
    ps := "Add-Type -AssemblyName System.Drawing,System.Windows.Forms; "
       . "$b=New-Object System.Drawing.Bitmap([System.Windows.Forms.Screen]::PrimaryScreen.Bounds.Width,"
       . "[System.Windows.Forms.Screen]::PrimaryScreen.Bounds.Height); "
       . "$g=[System.Drawing.Graphics]::FromImage($b); $g.CopyFromScreen(0,0,0,0,$b.Size); "
       . "$b.Save('" res "\" name ".png')"
    RunWait('powershell -NoProfile -Command "' ps '"', , "Hide")
}

; Wait for the ghost overlay window; returns ms waited or -1.
WaitOverlay(timeoutMs) {
    t0 := A_TickCount
    while (A_TickCount - t0 < timeoutMs) {
        if WinExist("ahk_class CaseComplete.Overlay")
            return A_TickCount - t0
        Sleep 100
    }
    return -1
}

TypeText(text) {
    SendText text
}

CloseWin(title) {
    try WinClose title, , 3
    catch
        log("close failed: " title)
}

; ---------- readiness: model answering ----------
t0 := A_TickCount
ready := false
while (A_TickCount - t0 < 600000) {
    if ProcessExist("llama-server.exe") {
        ready := true
        break
    }
}
log("server_ready=" ready " after_ms=" (A_TickCount - t0))
Sleep 5000

; ---------- 1. Notepad ----------
Run "notepad.exe"
try WinWaitActive "ahk_exe notepad.exe", , 15
catch
    log("WARN: notepad window wait timed out")
Sleep 1000
Send "{Esc}"  ; dismiss Win11 tip popups before typing
Sleep 500
Typed1 := "Hi Sarah, thanks for sending the revised contract. I reviewed the payment terms and they look good to "
TypeText(Typed1)
t0 := A_TickCount
lat := WaitOverlay(20000)
wallMs := (lat >= 0) ? (A_TickCount - t0) : -1
log("notepad_overlay_ms=" wallMs)
Shot("cc-notepad-ghost")
if lat >= 0 {
    Send "{Tab}"
    Sleep 1200
}
WinActivate "ahk_exe notepad.exe"
npText := ""
try npText := ControlGetText("RichEditD2DPT1", "ahk_exe notepad.exe")
if (npText = "")
    try npText := ControlGetText("Edit1", "ahk_exe notepad.exe")
accepted := (StrLen(npText) > StrLen(Typed1) + 5)
log("notepad_accept_grew=" accepted " typed_len=" StrLen(Typed1) " final_len=" StrLen(npText))
FileAppend(npText, res "\notepad-text.txt")
CloseWin "ahk_exe notepad.exe"
Sleep 800
try ProcessClose "notepad.exe"  ; no save prompt
Sleep 500
Sleep 800
; discard save prompt if any
; ---------- 2. Password field ----------
Run ws "\harness\pwfixture.exe " res "\pwfixture.txt"
try WinWaitActive "PwFixture", , 10
catch
    log("WARN: pwfixture wait timed out")
Sleep 700
TypeText("hunter22")
Sleep 4000
pwSeen := WinExist("ahk_class CaseComplete.Overlay") ? 1 : 0
log("password_overlay_seen=" pwSeen)
Shot("cc-password")
CloseWin "PwFixture"
Sleep 1000

; ---------- 3. Edge textarea ----------
; keep the recording clear: hide console windows (CC_CONSOLE trace, shells)
; so they cannot cover the Edge ghost overlay
for cls in ["ahk_class ConsoleWindowClass", "ahk_class CASCADIA_HOSTING_WINDOW_CLASS"]
    for hwnd in WinGetList(cls)
        try WinMinimize("ahk_id " hwnd)
Sleep 500
Run 'msedge.exe --no-first-run --no-default-browser-check --disable-features=msEdgeFirstRun --new-window "file:///' StrReplace(ws "\harness\field.html", "\", "/") '"'
try WinWaitActive "harness-field", , 20
catch
    log("WARN: edge wait timed out")
Sleep 2500
TypeText("Hi Sarah, thanks for sending the revised contract. I reviewed the payment terms and they look good to ")
t0 := A_TickCount
lat := WaitOverlay(25000)
wallMs := (lat >= 0) ? (A_TickCount - t0) : -1
log("edge_overlay_ms=" wallMs)
Shot("cc-edge-ghost")
if lat >= 0 {
    Send "{Tab}"
    Sleep 1200
    Shot("cc-edge-accepted")
}
log("harness_done=1")
CloseWin "harness-field"
ExitApp
