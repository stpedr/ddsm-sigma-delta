import base64
from pathlib import Path

ROOT = Path(__file__).resolve().parent
fig_sqnr_path = ROOT / "figs" / "fig20_sqnr_ef2_cifb2_mash111.png"
fig_comp_path = ROOT / "figs" / "fig22_comparativo_quatro_arquiteturas.png"

with open(fig_sqnr_path, "rb") as f:
    img_sqnr_b64 = base64.b64encode(f.read()).decode("utf-8")

with open(fig_comp_path, "rb") as f:
    img_comp_b64 = base64.b64encode(f.read()).decode("utf-8")

html_content = f'''<!DOCTYPE html>
<html lang="pt-BR">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>DDSM — Caracterização Comparativa das 4 Arquiteturas (Sky130 HD)</title>
  <script src="https://cdn.tailwindcss.com"></script>
</head>
<body class="bg-slate-950 text-slate-100 antialiased p-4 md:p-8 flex justify-center min-h-screen">
  <div class="max-w-6xl w-full bg-slate-900 border border-slate-800 rounded-2xl p-6 md:p-8 shadow-2xl space-y-6">

    <!-- Cabeçalho Executivo -->
    <div class="flex flex-col md:flex-row md:items-center justify-between border-b border-slate-800 pb-5 gap-3">
      <div>
        <div class="flex flex-wrap items-center gap-2">
          <span class="px-2.5 py-0.5 text-xs font-semibold rounded-full bg-blue-500/20 text-blue-400 border border-blue-500/30">PDK Aberto Sky130 HD (130 nm)</span>
          <span class="px-2.5 py-0.5 text-xs font-semibold rounded-full bg-emerald-500/20 text-emerald-400 border border-emerald-500/30">Layout Completo (0 DRC / 0 LVS) • Sem Tapeout Obrigatório</span>
          <span class="px-2.5 py-0.5 text-xs font-semibold rounded-full bg-purple-500/20 text-purple-300 border border-purple-500/30">Cronograma: até 18/Dez/2026</span>
        </div>
        <h1 class="text-2xl md:text-3xl font-extrabold tracking-tight text-white mt-2">DDSM: Caracterização Comparativa de 4 Arquiteturas em Silício</h1>
        <p class="text-sm text-slate-400">1ª Ordem (ddsm1) • 2ª Ordem CIFB (ddsm2) • 2ª Ordem Error-Feedback (ddsm_ef2) • 3ª Ordem MASH 1-1-1</p>
      </div>
      <div class="bg-slate-950/80 border border-slate-800 rounded-xl px-4 py-2.5 text-right self-start md:self-auto">
        <span class="text-xs text-slate-400 uppercase tracking-wider font-semibold block">Status do Estudo</span>
        <span class="text-base font-bold text-emerald-400 flex items-center gap-1.5 justify-end">
          <span class="w-2.5 h-2.5 rounded-full bg-emerald-400"></span> Consolidado (RTL → GDSII)
        </span>
      </div>
    </div>

    <!-- Tabela Consolidada Final (Fonte Única: results/caracterizacao.yml) -->
    <div class="bg-slate-950/80 border border-slate-800 rounded-xl p-4 space-y-3">
      <div class="flex flex-col sm:flex-row sm:items-center justify-between gap-2">
        <h2 class="text-xs font-bold uppercase tracking-wider text-emerald-400">
          Tabela Consolidada Final — Desempenho, Potência Dinâmica (VCD) e Pós-Layout (OpenLane v2.3.10)
        </h2>
        <span class="text-[11px] font-mono text-slate-400">Fonte única: results/caracterizacao.yml • 100 MHz • TT 25 °C 1,80 V</span>
      </div>

      <div class="overflow-x-auto">
        <table class="w-full text-left border-collapse text-xs">
          <thead>
            <tr class="border-b border-slate-800 text-slate-400 uppercase text-[10px]">
              <th class="py-2.5 px-2.5">Arquitetura</th>
              <th class="py-2.5 px-2">Saída</th>
              <th class="py-2.5 px-2">NTF [16..512]<br><span class="normal-case text-[9px] text-slate-500">(Entrada Float)</span></th>
              <th class="py-2.5 px-2">SQNR @ OSR=64<br><span class="normal-case text-[9px] text-slate-500">(Entrada 16b)</span></th>
              <th class="py-2.5 px-2">Área Core<br><span class="normal-case text-[9px] text-slate-500">(Pós-Layout)</span></th>
              <th class="py-2.5 px-2">f_max SPEF<br><span class="normal-case text-[9px] text-slate-500">(TT / SS)</span></th>
              <th class="py-2.5 px-2">Potência VCD<br><span class="normal-case text-[9px] text-slate-500">(Senoide / DC)</span></th>
              <th class="py-2.5 px-2">E_conv<br><span class="normal-case text-[9px] text-slate-500">(OSR=64)</span></th>
              <th class="py-2.5 px-2 text-center">DRC/LVS</th>
            </tr>
          </thead>
          <tbody class="divide-y divide-slate-800/60 text-slate-200">
            <tr class="bg-slate-900/40 text-slate-400">
              <td class="py-2 px-2.5 font-semibold text-emerald-300">Piso Input 16b (u/FS)</td>
              <td class="py-2 px-2">16 bits</td>
              <td class="py-2 px-2">3,06 dB/oit</td>
              <td class="py-2 px-2 font-semibold text-emerald-300">110,2 dB (teto)</td>
              <td class="py-2 px-2">—</td>
              <td class="py-2 px-2">—</td>
              <td class="py-2 px-2">—</td>
              <td class="py-2 px-2">—</td>
              <td class="py-2 px-2 text-center">—</td>
            </tr>
            <tr class="hover:bg-slate-900/50">
              <td class="py-2.5 px-2.5 font-semibold text-white">1ª Ordem (ddsm1)</td>
              <td class="py-2.5 px-2">1 bit</td>
              <td class="py-2.5 px-2">8,83 dB/oit</td>
              <td class="py-2.5 px-2">46,6 dB (7,4 b)</td>
              <td class="py-2.5 px-2 font-semibold text-white">5.439,0 µm²</td>
              <td class="py-2.5 px-2 font-semibold text-emerald-300">188,2 / 116,3 MHz</td>
              <td class="py-2.5 px-2">0,259 mW <span class="text-[10px] text-slate-400">(0,12–0,21)</span></td>
              <td class="py-2.5 px-2 font-semibold">165,8 pJ</td>
              <td class="py-2.5 px-2 text-center"><span class="px-1.5 py-0.5 rounded bg-emerald-500/20 text-emerald-400 font-bold text-[10px]">0 / 0</span></td>
            </tr>
            <tr class="hover:bg-slate-900/50">
              <td class="py-2.5 px-2.5 font-semibold text-white">2ª Ordem CIFB (ddsm2)</td>
              <td class="py-2.5 px-2">1 bit</td>
              <td class="py-2.5 px-2">14,96 dB/oit</td>
              <td class="py-2.5 px-2">70,7 dB (11,4 b)</td>
              <td class="py-2.5 px-2">11.861,4 µm²</td>
              <td class="py-2.5 px-2">173,7 / 103,4 MHz</td>
              <td class="py-2.5 px-2">0,522 mW <span class="text-[10px] text-slate-400">(0,27–0,44)</span></td>
              <td class="py-2.5 px-2">334,1 pJ</td>
              <td class="py-2.5 px-2 text-center"><span class="px-1.5 py-0.5 rounded bg-emerald-500/20 text-emerald-400 font-bold text-[10px]">0 / 0</span></td>
            </tr>
            <tr class="hover:bg-slate-900/50 bg-blue-950/20">
              <td class="py-2.5 px-2.5 font-semibold text-blue-300">2ª Ordem EF (ddsm_ef2)</td>
              <td class="py-2.5 px-2">1 bit</td>
              <td class="py-2.5 px-2">15,10 dB/oit</td>
              <td class="py-2.5 px-2">70,2 dB (11,4 b)</td>
              <td class="py-2.5 px-2 font-semibold text-blue-300">11.272,1 µm² (−5,0%)</td>
              <td class="py-2.5 px-2">157,7 / 96,4 MHz</td>
              <td class="py-2.5 px-2 font-semibold text-blue-300">0,505 mW (−3,3%)</td>
              <td class="py-2.5 px-2 font-semibold text-blue-300">323,2 pJ</td>
              <td class="py-2.5 px-2 text-center"><span class="px-1.5 py-0.5 rounded bg-emerald-500/20 text-emerald-400 font-bold text-[10px]">0 / 0</span></td>
            </tr>
            <tr class="hover:bg-slate-900/50">
              <td class="py-2.5 px-2.5 font-semibold text-amber-300">3ª Ordem MASH 1-1-1</td>
              <td class="py-2.5 px-2 font-semibold text-amber-300">4 bits*</td>
              <td class="py-2.5 px-2 font-semibold">21,11 dB/oit</td>
              <td class="py-2.5 px-2 font-semibold text-amber-300">100,1 dB (16,3 b)*</td>
              <td class="py-2.5 px-2">19.590,0 µm²</td>
              <td class="py-2.5 px-2">172,7 / 102,3 MHz</td>
              <td class="py-2.5 px-2">0,845 mW <span class="text-[10px] text-slate-400">(0,45–0,77)</span></td>
              <td class="py-2.5 px-2">540,8 pJ</td>
              <td class="py-2.5 px-2 text-center"><span class="px-1.5 py-0.5 rounded bg-emerald-500/20 text-emerald-400 font-bold text-[10px]">0 / 0</span></td>
            </tr>
          </tbody>
        </table>
      </div>
      <p class="text-[11px] text-slate-400">
        * <strong>Ressalva MASH 1-1-1:</strong> saída multi-nível de 4 bits / 8 níveis (não 1 bit), deslocando o custo de filtragem/decimação (CIC/sinc multi-bit ou DAC DEM) para fora do bloco medido. Potência medida via OpenSTA 2.6.0 <code>read_vcd</code> com 100% dos pinos anotados nos mesmos vetores do SQNR.
      </p>
    </div>

    <!-- Gráficos Comparativos (Base64 Embutido) -->
    <div class="grid grid-cols-1 md:grid-cols-2 gap-4">
      <div class="bg-white rounded-xl p-3 shadow-lg border border-slate-700 flex flex-col items-center">
        <img src="data:image/png;base64,{img_sqnr_b64}" alt="SQNR x OSR das 4 arquiteturas e Piso Input 16b" class="w-full h-auto rounded-lg" />
        <div class="text-xs font-semibold text-slate-700 pt-2 border-t border-slate-200 mt-2 w-full text-center">
          SQNR × OSR (BH-4 periódica): Piso <code>Input 16b</code> (+3 dB/oit) limita o MASH em OSR ≥ 128
        </div>
      </div>
      <div class="bg-white rounded-xl p-3 shadow-lg border border-slate-700 flex flex-col items-center">
        <img src="data:image/png;base64,{img_comp_b64}" alt="Panorama Comparativo das 4 Arquiteturas" class="w-full h-auto rounded-lg" />
        <div class="text-xs font-semibold text-slate-700 pt-2 border-t border-slate-200 mt-2 w-full text-center">
          Panorama comparativo: SQNR × Amplitude, SQNR × OSR, Complexidade e Recuperação
        </div>
      </div>
    </div>

    <!-- 4 Achados Principais -->
    <div class="grid grid-cols-1 md:grid-cols-4 gap-3.5">
      <div class="bg-slate-950/70 border border-slate-800 rounded-xl p-3.5">
        <div class="text-[11px] font-bold uppercase tracking-wider text-emerald-400 mb-1">1. Regra de W_IN Mínimo</div>
        <p class="text-xs text-slate-300 leading-relaxed">
          Piso da palavra de 16 bits cresce <strong>+3 dB/oit</strong> enquanto a NTF cai <strong>(6L+3) dB/oit</strong>. No MASH (L=3), a folga (~9 dB em OSR 64) esgota-se em OSR 128 — exigindo <strong>20 bits</strong> (OSR 128) ou <strong>23 bits</strong> (OSR 256).
        </p>
      </div>
      <div class="bg-blue-950/20 border border-blue-800/40 rounded-xl p-3.5">
        <div class="text-[11px] font-bold uppercase tracking-wider text-blue-400 mb-1">2. EF2 Domina CIFB (1 bit)</div>
        <p class="text-xs text-slate-300 leading-relaxed">
          Mesma resolução (70,2 vs 70,7 dB), com <strong>−5,0% de área de core</strong>, <strong>−15,1% de wirelength</strong>, <strong>−3,3% a −20,6% de potência real</strong> e desaturação em <strong>1 ciclo</strong> (vs. 25 ciclos no CIFB).
        </p>
      </div>
      <div class="bg-purple-950/20 border border-purple-800/40 rounded-xl p-3.5">
        <div class="text-[11px] font-bold uppercase tracking-wider text-purple-300 mb-1">3. Inversão de f_max Resolvida</div>
        <p class="text-xs text-slate-300 leading-relaxed">
          Pós-layout com SPEF e configuração idêntica, <code>ddsm1</code> lidera (<strong>188,2 MHz</strong>) sobre <code>ddsm2</code> (173,7 MHz), <code>MASH</code> (172,7 MHz) e <code>EF2</code> (157,7 MHz) — desfazendo o artefato da síntese isolada.
        </p>
      </div>
      <div class="bg-amber-950/20 border border-amber-800/40 rounded-xl p-3.5">
        <div class="text-[11px] font-bold uppercase tracking-wider text-amber-400 mb-1">4. Artigo & Trabalho Futuro</div>
        <p class="text-xs text-slate-300 leading-relaxed">
          Artigo completo consolidado em <code>docs/artigo_ddsm_comparativo.md</code>. Próximo passo (trabalho futuro): incluir o filtro de decimação multi-bit (CIC/sinc) para quantificar o custo sistêmico completo do MASH.
        </p>
      </div>
    </div>

    <!-- Rodapé -->
    <div class="flex items-center justify-between text-[11px] text-slate-400 pt-2 border-t border-slate-800">
      <span>Projeto DDSM • SkyWater Sky130 HD • OpenLane v2.3.10 • OpenSTA 2.6.0</span>
      <span class="font-medium text-slate-300">Consolidado com 0 DRC / 0 LVS nas 4 arquiteturas</span>
    </div>

  </div>
</body>
</html>
'''

docs_target = ROOT / "docs" / "slide_reuniao.html"
docs_target.write_text(html_content, encoding="utf-8")
print(f"Slide atualizado gerado em: {docs_target}")
