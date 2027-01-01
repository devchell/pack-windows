// Atualização do próprio programa. Sem janela, para dar para testar.
// A trava é a assinatura: só instala arquivo assinado com a chave de quem publica.
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.Net;
using System.Reflection;
using System.Security.Cryptography;
using System.Web.Script.Serialization;

public static class Atualizacao
{
    public static bool Assinado(byte[] dados, byte[] assinatura, string chavePublica)
    {
        try
        {
            // 24 = provedor com SHA-256.
            using (var rsa = new RSACryptoServiceProvider(new CspParameters(24)))
            {
                rsa.PersistKeyInCsp = false;
                rsa.FromXmlString(chavePublica);
                return rsa.VerifyData(dados, "SHA256", assinatura);
            }
        }
        catch (CryptographicException) { return false; }
    }

    // Da resposta de "releases/latest": versão, endereço do programa e da assinatura.
    public static string[] Lancamento(string json)
    {
        var r = new JavaScriptSerializer().DeserializeObject(json) as Dictionary<string, object>;
        object tag, lista;
        if (r == null || !r.TryGetValue("tag_name", out tag) || !r.TryGetValue("assets", out lista)) return null;
        Version versao;
        if (!Version.TryParse(Convert.ToString(tag).TrimStart('v'), out versao)) return null;
        string exe = null, sig = null;
        foreach (Dictionary<string, object> a in (object[])lista)
        {
            var nome = Convert.ToString(a["name"]);
            var url = Convert.ToString(a["browser_download_url"]);
            if (!url.StartsWith("https://", StringComparison.Ordinal)) continue;
            if (nome == "PackWindows.exe") exe = url;
            else if (nome == "PackWindows.exe.sig") sig = url;
        }
        return exe == null || sig == null ? null : new[] { versao.ToString(), exe, sig };
    }

    public static bool MaisNova(Version candidata, Version atual)
    {
        return Tres(candidata) > Tres(atual);
    }

    static Version Tres(Version v) { return new Version(v.Major, v.Minor, Math.Max(v.Build, 0)); }

    public static byte[] Baixar(string url, int limite)
    {
        if (!url.StartsWith("https://", StringComparison.Ordinal)) throw new InvalidOperationException("Só baixo por https.");
        ServicePointManager.SecurityProtocol = (SecurityProtocolType)3072; // TLS 1.2
        var pedido = (HttpWebRequest)WebRequest.Create(url);
        pedido.UserAgent = "PackWindows";
        pedido.Timeout = pedido.ReadWriteTimeout = 15000;
        using (var resposta = pedido.GetResponse())
        using (var origem = resposta.GetResponseStream())
        using (var destino = new MemoryStream())
        {
            var bloco = new byte[65536];
            int n;
            while ((n = origem.Read(bloco, 0, bloco.Length)) > 0)
            {
                destino.Write(bloco, 0, n);
                if (destino.Length > limite) throw new InvalidDataException("O arquivo baixado é grande demais.");
            }
            return destino.ToArray();
        }
    }

    // Troca o executável e chama abrir(). Qualquer falha devolve o programa anterior.
    // O Windows deixa renomear um .exe aberto, mas não apagar: o anterior fica como .old.
    public static void Trocar(string exe, byte[] novo, byte[] assinatura, string chavePublica, Version atual, Action<string> abrir)
    {
        string temporario = exe + ".novo", antigo = exe + ".old";
        bool movido = false, instalado = false;
        try
        {
            File.WriteAllBytes(temporario, novo);
            File.Delete(antigo);
            File.Move(exe, antigo);
            movido = true;
            File.Move(temporario, exe);
            instalado = true;
            // Confere o arquivo já no lugar e segura ele aberto: ninguém troca entre a conferência e a abertura.
            using (var f = new FileStream(exe, FileMode.Open, FileAccess.Read, FileShare.Read))
            {
                var dados = new byte[f.Length];
                int lido = 0, n;
                while (lido < dados.Length && (n = f.Read(dados, lido, dados.Length - lido)) > 0) lido += n;
                if (!Assinado(dados, assinatura, chavePublica)) throw new InvalidDataException("A assinatura da versão nova não confere.");
                if (!MaisNova(AssemblyName.GetAssemblyName(exe).Version, atual)) throw new InvalidDataException("O arquivo baixado não é mais novo que este.");
                abrir(exe);
            }
        }
        catch
        {
            if (instalado) File.Delete(exe);
            if (movido) File.Move(antigo, exe);
            File.Delete(temporario);
            throw;
        }
    }

    public static void Abrir(string exe)
    {
        Process.Start(new ProcessStartInfo(exe) { UseShellExecute = false, CreateNoWindow = true });
    }

    public static void LimparAntigo(string exe)
    {
        try { File.Delete(exe + ".old"); }
        catch (IOException) { }                  // a versão anterior ainda está fechando
        catch (UnauthorizedAccessException) { }  // idem
    }
}
