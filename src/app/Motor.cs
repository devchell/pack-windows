// PowerShell do Windows rodando dentro do programa. Uma chamada por vez.
using System;
using System.Collections.Generic;
using System.IO;
using System.Management.Automation;
using System.Management.Automation.Runspaces;
using System.Reflection;
using System.Text;
using System.Web.Script.Serialization;

sealed class Motor : IDisposable
{
    static readonly string[] Partes = { "00-base.ps1", "20-sistema.ps1", "30-diario.ps1", "40-ponto.ps1", "leitura.ps1" };
    Runspace runspace;
    readonly object trava = new object();

    void Abrir()
    {
        if (runspace != null) return;
        // Só os módulos do Windows PowerShell. A política vale apenas para este processo.
        Environment.SetEnvironmentVariable("PSModulePath", Path.Combine(Environment.SystemDirectory, @"WindowsPowerShell\v1.0\Modules"));
        Environment.SetEnvironmentVariable("PSExecutionPolicyPreference", "Bypass");
        var tudo = new StringBuilder();
        foreach (var parte in Partes)
            using (var r = new StreamReader(Assembly.GetExecutingAssembly().GetManifestResourceStream(parte), Encoding.UTF8))
                tudo.AppendLine(r.ReadToEnd());
        var novo = RunspaceFactory.CreateRunspace(InitialSessionState.CreateDefault());
        novo.Open();
        novo.SessionStateProxy.SetVariable("RegistroPW", new RegistroPS());
        using (var ps = PowerShell.Create())
        {
            ps.Runspace = novo;
            ps.AddScript(tudo.ToString(), false).Invoke();
        }
        runspace = novo;
    }

    string Texto(string comando, params object[] args)
    {
        lock (trava)
        {
            Abrir();
            using (var ps = PowerShell.Create())
            {
                ps.Runspace = runspace;
                ps.AddCommand(comando);
                foreach (var a in args) ps.AddArgument(a);
                string ultimo = null;
                foreach (var item in ps.Invoke())
                    if (item != null && item.BaseObject is string) ultimo = (string)item.BaseObject;
                return ultimo;
            }
        }
    }

    static Dictionary<string, object> Ler(string json)
    {
        if (string.IsNullOrEmpty(json)) return null;
        var s = new JavaScriptSerializer { MaxJsonLength = int.MaxValue };
        return s.DeserializeObject(json) as Dictionary<string, object>;
    }

    public Dictionary<string, object> Cache()
    {
        var d = Ler(Texto("Get-CachePW"));
        return d != null && d.ContainsKey("formato") && Convert.ToInt32(d["formato"]) == 1 ? d : null;
    }

    public Dictionary<string, object> Analisar()
    {
        var d = Ler(Texto("Get-LeituraPW"));
        if (d == null) throw new InvalidOperationException("O PowerShell não respondeu.");
        return d;
    }

    public Dictionary<string, object> CriarPonto(bool podeLigar)
    {
        var d = Ler(Texto("New-PontoAppPW", podeLigar));
        if (d == null) throw new InvalidOperationException("O PowerShell não respondeu.");
        return d;
    }

    public void Dispose()
    {
        if (runspace != null) runspace.Dispose();
    }
}
