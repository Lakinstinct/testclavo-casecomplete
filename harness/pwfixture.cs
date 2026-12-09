// Password-field fixture for the ghost-text harness.
// One normal box and one system password box; logs what each receives.
using System;
using System.Drawing;
using System.IO;
using System.Windows.Forms;

public class PwFixture : Form {
    TextBox normal, pw;
    string logPath;
    public PwFixture(string logPath) {
        this.logPath = logPath;
        this.Text = "PwFixture";
        this.Width = 420; this.Height = 200;
        normal = new TextBox { Left = 20, Top = 20, Width = 360 };
        pw = new TextBox { Left = 20, Top = 60, Width = 360, UseSystemPasswordChar = true };
        this.Controls.Add(normal);
        this.Controls.Add(pw);
        this.Shown += (s, e) => { pw.Focus(); };  // Focus() in ctor doesn't stick
    }
    protected override void OnFormClosing(FormClosingEventArgs e) {
        File.WriteAllText(logPath, "normal=[" + normal.Text + "] password_len=" + pw.Text.Length);
        base.OnFormClosing(e);
    }
    public static void Main(string[] args) {
        Application.Run(new PwFixture(args.Length > 0 ? args[0] : "pwfixture.txt"));
    }
}
