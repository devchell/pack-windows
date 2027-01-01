using System;
using System.Collections.Generic;
using System.Text.RegularExpressions;

// O programa trabalha em português: perguntas, opções e cores são reconhecidas pelo texto.
// A tradução acontece só na hora de desenhar, para a lógica não mudar com o idioma.
// Dicionário: uma linha por texto, "português TAB inglês". "=" quer dizer igual nos dois.
public static class Idioma
{
    public static bool Ingles;

    sealed class Modelo
    {
        public Regex Busca;
        public string Saida, Inicio, Fim;
        public int Letras, Tamanho, Valores;
    }

    static readonly Dictionary<string, string> exatos = new Dictionary<string, string>(StringComparer.Ordinal);
    static readonly List<Modelo> modelos = new List<Modelo>();
    static readonly Dictionary<string, string> memoria = new Dictionary<string, string>(StringComparer.Ordinal);
    static readonly Regex Marca = new Regex(@"\{(\d+)\}");
    static readonly Regex Colunas = new Regex(@"(\s{2,})");
    static readonly Regex Frases = new Regex(@"(?<=[.!?])( )");

    // O que a pessoa digita volta para português, porque os scripts só conhecem essas palavras.
    public static string Digitado(string texto)
    {
        if (!Ingles) return texto;
        string t = texto.Trim();
        if (t.Equals("restart", StringComparison.OrdinalIgnoreCase)) return "REINICIAR";
        var data = Regex.Match(t, @"^(today|yesterday)(\s.*)?$", RegexOptions.IgnoreCase);
        if (!data.Success) return texto;
        return (data.Groups[1].Value.Length == 5 ? "hoje" : "ontem") + data.Groups[2].Value;
    }

    public static void Carregar(string dicionario)
    {
        exatos.Clear(); modelos.Clear(); memoria.Clear();
        foreach (string bruta in dicionario.Split('\n'))
        {
            string linha = bruta.TrimEnd('\r').TrimStart('\uFEFF');
            if (linha.Length == 0 || linha[0] == '#') continue;
            string[] p = linha.Split('\t');
            if (p.Length != 2) continue;
            string en = p[1] == "=" ? p[0] : p[1];
            if (Marca.IsMatch(p[0])) Guardar(p[0], en);
            else exatos[p[0]] = en;
        }
        // Os modelos mais específicos são testados primeiro.
        modelos.Sort(delegate(Modelo a, Modelo b)
        {
            return a.Letras != b.Letras ? b.Letras.CompareTo(a.Letras) : b.Tamanho.CompareTo(a.Tamanho);
        });
    }

    static void Guardar(string pt, string en)
    {
        string[] partes = Marca.Split(pt); // literal, número, literal, número, literal
        var m = new Modelo { Saida = en, Inicio = partes[0], Fim = partes[partes.Length - 1] };
        string busca = "^";
        for (int i = 0; i < partes.Length; i++)
        {
            if (i % 2 == 1) { busca += "(?<v" + partes[i] + ">.*?)"; m.Valores++; continue; }
            busca += Regex.Escape(partes[i]);
            m.Tamanho += partes[i].Length;
            foreach (char c in partes[i]) if (char.IsLetter(c)) m.Letras++;
        }
        if (m.Tamanho == 0) return; // só valores: casaria com qualquer coisa
        m.Busca = new Regex(busca + "$");
        modelos.Add(m);
    }

    public static string Tr(string texto)
    {
        if (!Ingles || string.IsNullOrEmpty(texto)) return texto;
        string pronto;
        if (memoria.TryGetValue(texto, out pronto)) return pronto;
        pronto = Traduzir(texto);
        if (memoria.Count > 4000) memoria.Clear();
        memoria[texto] = pronto;
        return pronto;
    }

    static string Traduzir(string texto)
    {
        if (texto.IndexOf('\n') >= 0)
        {
            string[] linhas = texto.Split('\n');
            for (int i = 0; i < linhas.Length; i++) linhas[i] = Tr(linhas[i]);
            return string.Join("\n", linhas);
        }
        string nucleo = texto.Trim();
        if (nucleo.Length == 0) return texto;
        string achado = Procurar(nucleo);
        if (achado == null) return texto;
        int antes = texto.Length - texto.TrimStart().Length;
        return texto.Substring(0, antes) + achado + texto.Substring(antes + nucleo.Length);
    }

    static string Procurar(string s)
    {
        string en;
        if (exatos.TryGetValue(s, out en)) return en;
        foreach (Modelo m in modelos)
        {
            if (!s.StartsWith(m.Inicio, StringComparison.Ordinal) || !s.EndsWith(m.Fim, StringComparison.Ordinal)) continue;
            Match achado = m.Busca.Match(s);
            if (!achado.Success || !Vale(m, achado)) continue;
            return Marca.Replace(m.Saida, delegate(Match v) { return Tr(achado.Groups["v" + v.Groups[1].Value].Value); });
        }
        return PorPartes(s, Colunas) ?? PorPartes(s, Frases);
    }

    // Um modelo quase sem letras, como "{0} de {1}", só vale com números: senão pegaria "Serviço de nuvem".
    static bool Vale(Modelo m, Match achado)
    {
        if (m.Letras >= 3) return true;
        int numeros = 0;
        for (int i = 1; i < achado.Groups.Count; i++)
            if (achado.Groups[i].Length > 0 && char.IsDigit(achado.Groups[i].Value[0])) numeros++;
        return numeros >= Math.Min(2, m.Valores);
    }

    static string PorPartes(string s, Regex corte)
    {
        string[] partes = corte.Split(s);
        if (partes.Length < 2) return null;
        bool mudou = false;
        for (int i = 0; i < partes.Length; i += 2)
        {
            string nova = Tr(partes[i]);
            if (nova != partes[i]) { partes[i] = nova; mudou = true; }
        }
        return mudou ? string.Concat(partes) : null;
    }
}
