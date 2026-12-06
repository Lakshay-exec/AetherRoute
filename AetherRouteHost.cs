using System;
using System.IO;
using System.Management.Automation;
using System.Management.Automation.Runspaces;
using System.Reflection;
using System.Text;
using System.Threading;
using System.Windows.Forms;

namespace AetherRouteLauncher
{
    internal static class Program
    {
        [STAThread]
        private static void Main()
        {
            try
            {
                string scriptText;
                Assembly asm = Assembly.GetExecutingAssembly();
                using (Stream stream = asm.GetManifestResourceStream("AetherRoute_V7.ps1"))
                {
                    if (stream == null)
                    {
                        MessageBox.Show("Embedded script resource AetherRoute_V7.ps1 not found.", "AetherRoute V7", MessageBoxButtons.OK, MessageBoxIcon.Error);
                        return;
                    }
                    using (StreamReader reader = new StreamReader(stream, Encoding.UTF8, true))
                    {
                        scriptText = reader.ReadToEnd();
                    }
                }

                Runspace rs = RunspaceFactory.CreateRunspace();
                rs.ApartmentState = ApartmentState.STA;
                rs.ThreadOptions = PSThreadOptions.ReuseThread;
                rs.Open();

                using (rs)
                using (PowerShell ps = PowerShell.Create())
                {
                    ps.Runspace = rs;
                    ps.AddScript(scriptText);
                    ps.Invoke();

                    if (ps.HadErrors && ps.Streams.Error.Count > 0)
                    {
                        StringBuilder sb = new StringBuilder();
                        foreach (ErrorRecord err in ps.Streams.Error)
                        {
                            sb.AppendLine(err.ToString());
                        }
                        MessageBox.Show(sb.ToString(), "AetherRoute V7 Error", MessageBoxButtons.OK, MessageBoxIcon.Warning);
                    }
                }
            }
            catch (Exception ex)
            {
                MessageBox.Show(ex.ToString(), "AetherRoute V7 Fatal Error", MessageBoxButtons.OK, MessageBoxIcon.Error);
            }
        }
    }
}
