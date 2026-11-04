import base64
import os

png_path = r"c:\Users\pedro\ufam\CI\Repo CI Inovador\ddsm-sigma-delta\ddsm-sigma-delta\figs\fig_slide_comparativo.png"
with open(png_path, "rb") as f:
    img_b64 = base64.b64encode(f.read()).decode("utf-8")

html_content = f'''<!DOCTYPE html>
<html lang="pt-BR">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>Slide Executivo: DDSM 1ª vs 2ª Ordem</title>
  <script src="https://www.gstatic.com/antigravity/web/dev/tailwindcss.min.js"></script>
</head>
<body class="bg-slate-950 text-slate-100 antialiased p-4 md:p-8 flex justify-center min-h-screen">
  <div class="max-w-5xl w-full bg-slate-900 border border-slate-800 rounded-2xl p-6 md:p-8 shadow-2xl space-y-6">
    
    <!-- Cabeçalho Executivo -->
    <div class="flex flex-col md:flex-row md:items-center justify-between border-b border-slate-800 pb-5 gap-3">
      <div>
        <div class="flex items-center gap-2">
          <span class="px-2.5 py-0.5 text-xs font-semibold rounded-full bg-blue-500/20 text-blue-400 border border-blue-500/30">Tapeout UNIC-CASS (IEEE CASS)</span>
          <span class="px-2.5 py-0.5 text-xs font-semibold rounded-full bg-emerald-500/20 text-emerald-400 border border-emerald-500/30">Prazo: 10/Nov/2026 • Em Dia</span>
        </div>
        <h1 class="text-2xl md:text-3xl font-extrabold tracking-tight text-white mt-2">DDSM: Evolução da 1ª para a 2ª Ordem</h1>
        <p class="text-sm text-slate-400">Status técnico executivo • Alinhamento rápido de projeto</p>
      </div>
      <div class="bg-slate-950/80 border border-slate-800 rounded-xl px-4 py-2.5 text-right self-start md:self-auto">
        <span class="text-xs text-slate-400 uppercase tracking-wider font-semibold block">Status da Entrega</span>
        <span class="text-base font-bold text-emerald-400 flex items-center gap-1.5 justify-end">
          <span class="w-2.5 h-2.5 rounded-full bg-emerald-400 animate-pulse"></span> Contrato Congelado 🔒
        </span>
      </div>
    </div>

    <!-- Seção de Gráficos (Base64 Embutido 100% à prova de falha) -->
    <div class="space-y-2">
      <div class="flex items-center justify-between">
        <h2 class="text-sm font-bold uppercase tracking-wider text-slate-300 flex items-center gap-2">
          📈 Gráficos Comparativos: 1ª Ordem vs 2ª Ordem
        </h2>
        <span class="text-xs text-slate-400">Simulação Golden Model (Octave)</span>
      </div>
      
      <div class="bg-white rounded-xl p-3 shadow-lg border border-slate-700 flex flex-col items-center">
        <img src="data:image/png;base64,{img_b64}" alt="Gráficos Comparativos 1ª vs 2ª Ordem" class="w-full h-auto rounded-lg" />
        <div class="grid grid-cols-1 md:grid-cols-3 w-full text-center text-xs font-semibold text-slate-700 pt-2 border-t border-slate-200 mt-2 gap-1">
          <div>① Ruído na banda esmagado (40 dB/dec)</div>
          <div class="text-emerald-700 font-bold">② Salto de +24,7 dB (+4 bits de resolução)</div>
          <div>③ Estabilidade assegurada por saturação interna</div>
        </div>
      </div>
    </div>

    <!-- Tabela de Status Aprovado das 3 Verificações (Solicitado) -->
    <div class="bg-slate-950/80 border border-slate-800 rounded-xl p-4 space-y-3">
      <div class="flex items-center justify-between">
        <h3 class="text-xs font-bold uppercase tracking-wider text-emerald-400 flex items-center gap-2">
          ✅ Verificações do Modelo Saturado (Garantias para o Hardware)
        </h3>
        <span class="text-xs font-semibold px-2 py-0.5 rounded bg-emerald-950 text-emerald-300 border border-emerald-800/60">3 de 3 APROVADAS</span>
      </div>

      <div class="overflow-x-auto">
        <table class="w-full text-left border-collapse text-xs">
          <thead>
            <tr class="border-b border-slate-800 text-slate-400 uppercase text-[11px]">
              <th class="py-2.5 px-3">Verificação</th>
              <th class="py-2.5 px-3">Critério Rigoroso</th>
              <th class="py-2.5 px-3">Resultado Medido</th>
              <th class="py-2.5 px-3 text-center">Status</th>
            </tr>
          </thead>
          <tbody class="divide-y divide-slate-800/60 text-slate-200">
            <tr class="hover:bg-slate-900/50">
              <td class="py-2.5 px-3 font-semibold text-white">1. Saturação Inativa na Faixa</td>
              <td class="py-2.5 px-3 text-slate-400">Zero atuações em senoide, DC e rampa para |x| ≤ 0,90</td>
              <td class="py-2.5 px-3 text-slate-300"><strong class="text-white">0 eventos</strong> (ocupação máx: w1 46%, w2 59%)</td>
              <td class="py-2.5 px-3 text-center">
                <span class="inline-flex items-center px-2 py-0.5 rounded-full text-[11px] font-bold bg-emerald-500/20 text-emerald-400 border border-emerald-500/30">APROVADO</span>
              </td>
            </tr>
            <tr class="hover:bg-slate-900/50">
              <td class="py-2.5 px-3 font-semibold text-white">2. Ausência Total de Windup</td>
              <td class="py-2.5 px-3 text-slate-400">Recuperação em tempo finito após 2¹⁸ ciclos em ±FS</td>
              <td class="py-2.5 px-3 text-slate-300">Desatura em <strong class="text-white">≤ 25 ciclos</strong>; zero equilíbrio preso</td>
              <td class="py-2.5 px-3 text-center">
                <span class="inline-flex items-center px-2 py-0.5 rounded-full text-[11px] font-bold bg-emerald-500/20 text-emerald-400 border border-emerald-500/30">APROVADO</span>
              </td>
            </tr>
            <tr class="hover:bg-slate-900/50">
              <td class="py-2.5 px-3 font-semibold text-white">3. Preservação do Desempenho</td>
              <td class="py-2.5 px-3 text-slate-400">SNR idêntico com e sem saturação em A = 0,5 e 0,9</td>
              <td class="py-2.5 px-3 text-slate-300">ΔSNR = <strong class="text-white">0,0000 dB</strong> (<strong class="text-white">0 bits divergentes</strong> em 65k)</td>
              <td class="py-2.5 px-3 text-center">
                <span class="inline-flex items-center px-2 py-0.5 rounded-full text-[11px] font-bold bg-emerald-500/20 text-emerald-400 border border-emerald-500/30">APROVADO</span>
              </td>
            </tr>
          </tbody>
        </table>
      </div>
    </div>

    <!-- 4 Blocos da Reunião Rápida -->
    <div class="grid grid-cols-1 md:grid-cols-4 gap-3.5">
      
      <!-- Bloco 1: O que foi feito -->
      <div class="bg-slate-950/70 border border-slate-800 rounded-xl p-3.5 flex flex-col justify-between">
        <div>
          <div class="text-[11px] font-bold uppercase tracking-wider text-slate-400 mb-1 flex items-center gap-1.5">
            <span class="w-2 h-2 rounded-full bg-slate-400"></span> O que foi feito
          </div>
          <h3 class="text-sm font-bold text-white">Foco na 2ª Ordem</h3>
          <p class="text-xs text-slate-300 mt-1.5 leading-relaxed">
            • 1ª ordem já estava pronta e comprovada.<br>
            • Como alinhado na entrega passada, foco total no modelo de 2ª ordem.<br>
            • Equações em inteiros (1,1,1,2): zero perda por truncamento.
          </p>
        </div>
      </div>

      <!-- Bloco 2: O que vai dar certo -->
      <div class="bg-emerald-950/20 border border-emerald-800/40 rounded-xl p-3.5 flex flex-col justify-between">
        <div>
          <div class="text-[11px] font-bold uppercase tracking-wider text-emerald-400 mb-1 flex items-center gap-1.5">
            <span class="w-2 h-2 rounded-full bg-emerald-400"></span> O que vai dar certo
          </div>
          <h3 class="text-sm font-bold text-white">+24,1 dB de Ganho</h3>
          <p class="text-xs text-slate-300 mt-1.5 leading-relaxed">
            • SNR saltou de <strong>46,6 dB para 70,7 dB</strong> (pico de 71,3 dB em A=0,70).<br>
            • Equivalente a <strong>+4 bits de resolução</strong> com o mesmo clock.<br>
            • Modelo em ponto fixo 100% idêntico ao teórico.
          </p>
        </div>
      </div>

      <!-- Bloco 3: Riscos & O que poderia dar errado -->
      <div class="bg-amber-950/20 border border-amber-800/40 rounded-xl p-3.5 flex flex-col justify-between">
        <div>
          <div class="text-[11px] font-bold uppercase tracking-wider text-amber-400 mb-1 flex items-center gap-1.5">
            <span class="w-2 h-2 rounded-full bg-amber-400"></span> Risco Mitigado
          </div>
          <h3 class="text-sm font-bold text-white">Instabilidade em ±FS</h3>
          <p class="text-xs text-slate-300 mt-1.5 leading-relaxed">
            • Laço de 2ª ordem diverge se a entrada bater no fundo de escala.<br>
            • <strong>Solução:</strong> faixa especificada em <strong>|x| ≤ 0,90</strong> e saturação (19 e 21b).<br>
            • Sem circuito preso (recupera em ≤ 25 ciclos).
          </p>
        </div>
      </div>

      <!-- Bloco 4: Cronograma & Próximo Passo -->
      <div class="bg-blue-950/20 border border-blue-800/40 rounded-xl p-3.5 flex flex-col justify-between">
        <div>
          <div class="text-[11px] font-bold uppercase tracking-wider text-blue-400 mb-1 flex items-center gap-1.5">
            <span class="w-2 h-2 rounded-full bg-blue-400"></span> Próximo Passo
          </div>
          <h3 class="text-sm font-bold text-white">RTL Verilog 2ª Ordem</h3>
          <p class="text-xs text-slate-300 mt-1.5 leading-relaxed">
            • <strong>Atrasos: zero.</strong> Projeto rigorosamente no prazo.<br>
            • <strong>Próxima ação:</strong> codificar RTL com core comum compartilhado com a 1ª ordem.<br>
            • Validação bit a bit contra o golden model.
          </p>
        </div>
      </div>

    </div>

    <!-- Rodapé -->
    <div class="flex items-center justify-between text-[11px] text-slate-400 pt-2 border-t border-slate-800">
      <span>Projeto CI Inovador • Modulador Sigma-Delta Digital (DDSM)</span>
      <span class="font-medium text-slate-300">Pronto para Apresentação Rápida</span>
    </div>

  </div>
</body>
</html>
'''

# Salva no diretorio de artefatos
artifact_target = r"C:\Users\pedro\.gemini\antigravity\brain\56d319fc-5920-4cb4-af33-8c20da73e3a0\slide_reuniao.html"
with open(artifact_target, "w", encoding="utf-8") as f:
    f.write(html_content)

# Salva tambem na pasta docs do repositorio local
docs_target = r"c:\Users\pedro\ufam\CI\Repo CI Inovador\ddsm-sigma-delta\ddsm-sigma-delta\docs\slide_reuniao.html"
with open(docs_target, "w", encoding="utf-8") as f:
    f.write(html_content)

print("Slide gerado com sucesso com imagem base64 e tabela de status!")
