using System;
using System.Windows.Forms;
using Oracle.ManagedDataAccess.Client;

namespace OracleTableTransfer
{
    internal static class Program
    {
        [STAThread]
        private static void Main()
        {
            // The deployment machine can have NTS configured globally in
            // machine.config/sqlnet.ora. This tool always authenticates with
            // the Oracle user/password supplied in .env, so disable external
            // Windows authentication before the provider is initialized.
            OracleConfiguration.SqlNetAuthenticationServices = "(NONE)";
            Application.EnableVisualStyles();
            Application.SetCompatibleTextRenderingDefault(false);
            Application.Run(new MainForm());
        }
    }
}
