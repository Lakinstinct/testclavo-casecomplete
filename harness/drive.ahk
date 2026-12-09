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

; ---------- readiness: model + server up ----------
t0 := A_TickCount
ready := false
while (A_TickCount - t0 < 600000) {
    if ProcessExist("llama-server.exe") {
        ready := true
        break
    }
    Sleep 2000
}
log("server_ready=" ready " after_ms=" (A_TickCount - t0))
if !ready
    log("WARN: llama-server never appeared")
Sleep 15000  ; settle: model load

; ---------- 1. Notepad ----------
Run "notepad.exe"
WinWaitActive "ahk_exe notepad.exe", , 15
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
WinClose "ahk_exe notepad.exe"
Sleep 800
; discard save prompt if any
if WinExist("ahk_exe notepad.exe") {
    WinActivate
    Send "{Tab}{Enter}"
    Sleep 500
}

; ---------- 2. Password field ----------
Run ws "\harness\pwfixture.exe " res "\pwfixture.txt"
WinWaitActive "PwFixture", , 10
Sleep 700
TypeText("hunter22")
Sleep 4000
pwSeen := WinExist("ahk_class CaseComplete.Overlay") ? 1 : 0
log("password_overlay_seen=" pwSeen)
Shot("cc-password")
WinClose "PwFixture"
Sleep 1000

; ---------- 3. Edge textarea ----------
Run 'msedge.exe --new-window "file:///' StrReplace(ws "\harness\field.html", "\", "/") '"'
WinWaitActive "harness-field", , 20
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
WinClose "harness-field"
Sleep 500

log("harness_done=1")
ExitApp
