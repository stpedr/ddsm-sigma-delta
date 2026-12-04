# CLAUDE.md — contexto do projeto

## O que é

Prova de conceito em Verilog de quatro arquiteturas DDSM (1ª ordem, 2ª ordem CIFB,
2ª ordem Error-Feedback e 3ª ordem MASH 1-1-1), caracterização comparativa em
PDK aberto Sky130 (SkyWater 130 nm HD), fluxo aberto RTL-to-GDSII, layout sem
tapeout obrigatório, cronograma até 18/12/2026.

Não é um ΔΣ de ADC: não há filtro de laço analógico. Entrada digital de N bits,
totalmente síncrono e sintetizável (saída PDM de 1 bit nas ordens 1 e 2; multi-nível de 4 bits no MASH).

Pesquisa acadêmica em microeletrônica, sem aplicação-alvo fixa. A contribuição
pretendida é a caracterização comparativa rigorosa das quatro arquiteturas sob
as mesmas condições e métricas físicas em silício num PDK aberto.

## Contrato congelado (não alterar sem refazer os vetores)

| parâmetro | valor |
|---|---|
| `W_IN` | 16 bits, com sinal, complemento de dois |
| `GUARD` | 2 |
| `W_ACC` | 18 bits |
| realimentação | ±FS, com FS = 2^15 = 32768 |
| overflow | saturação, nunca wrap-around |
| reset | síncrono, ativo baixo; `acc = 0`, saída = 0 |
| latência | 1 ciclo |
| saída | 1 bit, {0,1} |

`W_IN` e `GUARD` existem num único arquivo, `rtl/ddsm1_params.vh`. O RTL e o
testbench fazem `` `include`` dele; o MATLAB lê com `model/le_params.m`.

## Estado atual

### Estrutura

- `rtl/ddsm1.v`: RTL, com extensão de sinal explícita na soma do acumulador
  (`acc_sx`, `din_sx`).
- `tb/tb_ddsm1.v`: comparação bit a bit. Lê direto `sim/vetores_*.txt`
  (`+VEC=`), tira N do arquivo e **recusa** vetores cujo cabeçalho
  `W_IN`/`W_ACC` difira do `.vh`.
- `model/ddsm1.m`: **única** implementação do laço do golden model (ponto fixo).
  `ddsm1_fixo.m` (senoide, excursão, vetores), `figuras_validacao.m`,
  `tons_idle_dc.m` e `varre_dc.m` a chamam.
- `model/grava_vetores.m`: único lugar que define o formato dos vetores.
- `model/snr_banda.m` (senoide) e `model/snr_banda_dc.m` (DC) medem o SNR na
  banda; `model/tom_idle.m` mede a frequência do tom idle;
  `model/pn_plato_prev.m` prevê a altura dos platôs.
- `docs/tons-idle.md`: registro técnico da caracterização dos tons idle.

### 2ª ordem (CIFB, Boser-Wooley), em andamento — `docs/ddsm2-cifb.md`

- Etapas 1, 2, 3, 4 e 5 concluídas: estrutura, NTF (1 − z⁻¹)², contrato congelado em
  `rtl/ddsm2_params.vh`, modelos `model/ddsm2_flut.m` (ganhos 0,5),
  `model/ddsm2.m` (forma inteira, **única** implementação do laço em ponto fixo),
  `model/ddsm2_satur.m` (validação do modelo saturado) e RTL em `rtl/ddsm2.v`.
  Ponto fixo e ponto flutuante têm 0 divergências; latência de 2 ciclos.
- Etapa 3 (estabilidade e contrato) **concluída e congelada**:
  - Contrato congelado: faixa especificada |x| ≤ 0,90 (u em [−29491, +29491]),
    W_I1 = 19 bits (±8·FS), W_I2 = 21 bits (±32·FS), saturação nos dois
    integradores (DDSM2_SAT = 1). A entrada continua aceitando qualquer palavra
    de 16 bits; a saturação protege o laço fora da faixa.
  - Três verificações no modelo saturado validadas (`model/ddsm2_satur.m`):
    (1) Saturação 100% inativa na faixa para senoide, DC e rampa (0 eventos,
    0 divergências, ocupação w1 46,2% e w2 59,4%);
    (2) Ausência de windup: o laço sai da saturação em ≤ 25 ciclos após 2¹⁸
    ciclos de sobrecarga extrema em −FS, +FS e alternância rápida/lenta;
    destravamento em ≤ 24 ciclos; nenhum equilíbrio saturado (desatura em até
    73 ciclos a partir de todos os cantos da caixa de saturação);
    (3) Efeito no desempenho nulo: SNR rigorosamente idêntico ao modelo sem
    saturação em A = 0,5 (70,7 dB) e A = 0,9 (68,6 dB), com 0 bits divergentes.
- Etapa 4 (RTL e verificação bit a bit) **concluída**:
  - `rtl/ddsm2.v`: RTL sintetizável com extensão explícita de sinal, pré-cálculo
    de $A_1\cdot FS$ e $A_2\cdot FS$, proteção contra wrap-around e quantizador registrado.
  - `tb/tb_ddsm2.v`: testbench bit a bit com checagem estrita de cabeçalho (`W_IN`, `W_I1`, `W_I2`).
  - `make lint2` (Verilator 5.032 `-Wall`): 0 avisos.
  - `make run2` (senoide A=0,50, 65 536 amostras): 0 divergências, 0 ovf.
  - `make dc2` (9 vetores: senoides A=0,5 e A=0,9, DC 0, ±0,5, ±0,9, extremos ±FS e rampa):
    9 de 9 batem bit a bit (0 divergências em 589 824 amostras; ovf idêntico ao modelo na saturação).
  - Controles negativos: arquivo inexistente e cabeçalho corrompido (`W_I1=20`) rejeitados no ciclo 0;
    inversão de bit detectada no índice exato ($i=42$).
  - `make synth2` (Sky130 HD): 398 células (42 FFs, área física 3.593,0 µm²).
    Área física $2,48\times$ a da 1ª ordem ($2,10\times$ FFs, 398 vs 169 células).
- Etapa 5 (Caracterização comparativa completa) **concluída**:
  - SQNR (Entrada 16 bits): 70,7 dB em OSR=64 (+24,1 dB sobre a 1ª ordem, +4,0 bits efetivos). Medida sob estímulo
    padronizado $A=0,50$ com janela Blackman-Harris periódica de 4 termos (denominador $N$, piso instrumental $>307\text{ dB}$;
    elimina tanto o vazamento de lóbulos laterais quanto o piso espúrio de 116,0 dB da janela `hann(N)` simétrica $N-1$).
    (Valores de 71,0 a 71,4 dB referem-se ao ponto de pico em $A=0,70$; para comparação justa na mesma
    amplitude nominal $A=0,50$, vale 70,7 dB). Inclinação da NTF [OSR 16..512] (Entrada Float): **14,96 dB/oitava**
    (14,97 dB/oitava com entrada de 16 bits, atingindo 116,02 dB em OSR=512). PSD com declive de 40 dB/década.
  - Tons idle DC: platôs internos eliminados na faixa útil; picos de ruído reduzidos em
    25 a 35 dB (em x=0 cai de −39,3 para −74,4 dBFS). Mediana no panorama de −77,8 dBFS.
  - Frequência máxima: 170,1 MHz (período 5,88 ns), preservando alta taxa de amostragem
    graças à avaliação em paralelo dos dois integradores.
  - Figuras geradas: `fig12_sqnr_osr_ordem1x2.png`, `fig13_psd_ordem1x2.png`,
    `fig14_excursao_w1_w2.png`, `fig15_panorama_ordem1x2.png`, `fig16_zooms_ddsm2.png`,
    `fig17_comparativo_platos_ordem1x2.png`.
- `le_params('ddsm2')` lê o contrato da 2ª ordem; `le_params()` continua
  lendo o da 1ª.

### 3ª ordem (MASH 1-1-1, cascata pipelinada) — `docs/ddsm3-mash111.md`

- Etapas 1, 2, 3, 4 e 5 **concluídas**:
  - Topologia: cascata pipelinada de três moduladores de 1ª ordem (`ddsm1`) com
    Digital Cancellation Logic (DCL):
    $S_{DCL}(z) = z^{-2} S_1(z) + z^{-1}(1 - z^{-1}) S_2(z) + (1 - z^{-1})^2 S_3(z)$.
    $\text{STF}(z) = z^{-3}$, $\text{NTF}(z) = (1 - z^{-1})^3$ (declive de 60 dB/década).
  - Contrato congelado em `rtl/ddsm_mash111_params.vh`: $W_{IN} = 16$, $W_{ACC} = 18$
    bits nos três estágios, saída multi-nível $W_{OUT} = 4$ bits em $[-7, +7]$
    (8 níveis ímpares), saturação preventiva inerte (`SAT = 1`).
  - Estabilidade incondicional: cada estágio é 1ª ordem autônomo com teto analítico
    em $2,0\cdot FS$ (65 536 LSB), garantindo 1 bit inteiro de folga em 18 bits em
    toda a faixa de entrada ($[-FS, +FS-1]$), com zero windup.
  - Verificação e RTL (`rtl/ddsm_mash111.v`, `tb/tb_ddsm_mash111.v`, `tb/test_ddsm_mash111.py`):
    - `make lint3` (Verilator 5.032 `-Wall`): 0 avisos.
    - `make run3` (senoide nominal $A=0,50$, 65 536 amostras): 0 divergências.
    - `make rampa3` (rampa full-scale): 0 divergências.
    - `make dc3` (suíte com 10 vetores de teste, 655 360 amostras): 10 de 10 batem bit a bit.
    - Síntese Sky130 HD: 660 células (64 FFs, área líquida de standard-cells 5.353,9 µm²; valor prévio de 5.992,4 µm² descartado como origem não rastreada).
    - `make cocotb3`: 4 de 4 testes PASS (reset, senoide, rampa, golden Python).
    - Controles negativos: arquivo inexistente e cabeçalho corrompido rejeitados no ciclo 0;
      inversão de bit detectada no índice exato ($i=42$).
  - Caracterização comparativa:
    - SQNR @ OSR=64 (Entrada 16 bits): **100,1 dB (16,3 bits efetivos)** [Saída multi-nível de 4 bits / 8 níveis, não 1 bit: desloca custo de decimação/filtragem para fora do bloco medido] (+53,5 dB sobre a 1ª ordem, +29,4 dB sobre a 2ª).
    - Inclinação da NTF [OSR 16..512] (Entrada Float): **21,11 dB/oitava** (teo: 21,07 dB/oitava), atingindo 144,04 dB em OSR 256 e 163,35 dB em OSR 512. No sistema com palavra de entrada de 16 bits ($W_{IN}=16$), o ruído de quantização unshaped da própria entrada ($\text{STF}=z^{-3}$, piso `Input 16b` subindo a $+3\text{ dB/oitava}$) deixa folga de $\sim 9,2\text{ dB}$ em OSR 64 ($110,18\text{ dB}$) e domina a partir de OSR 128 ($112,93\text{ dB}$ de piso contra $123,10\text{ dB}$ da NTF; sistema mede $112,19\text{ dB}$ em OSR 128 e $116,00\text{ dB}$ em OSR 256). Regra de casamento de $W_{IN}$ documentada em `docs/ddsm3-mash111.md`.
    - Tons idle DC: ruído em banda de −86,8 a −96,3 dBFS nos centros racionais.
    - Velocidade: 168,6 MHz reportados em STA isolada. (Nota: valor ligeiramente superior aos 145,3 MHz da 1ª ordem devido a diferenças de mapeamento do ABC/Yosys em compilações independentes; estruturalmente o caminho crítico do MASH replica o acumulador de 1ª ordem).
  - Figuras geradas: `figs/fig18_sqnr_ordem1x2x3.png`, `figs/fig19_psd_ordem1x2x3.png`.
- `le_params('ddsm_mash111')` lê o contrato da 3ª ordem.

### 2ª ordem Error-Feedback (EF2) — `docs/ddsm2-ef2.md`

- Etapas 1, 2, 3, 4 e 5 **concluídas**:
  - Topologia: quantizador direto com filtro FIR de erro $H_e(z) = 2z^{-1} - z^{-2}$,
    gerando $\text{NTF}(z) = 1 - H_e(z) = (1 - z^{-1})^2$ e $\text{STF}(z) = z^{-1}$.
  - Coeficientes exatos potências de 2 (zero erro de truncamento de coeficientes).
  - Contrato congelado em `rtl/ddsm_ef2_params.vh`: $W_{IN} = 16$, $W_E = 21$ bits
    ($\pm 32\cdot FS$), saturação preventiva inerte (`SAT = 1`), faixa recomendada $|u| \le 0,90\cdot FS$.
  - Estabilidade e desaturação instantânea:
    - Excursão máxima $\max|e| = 16,24\cdot FS$ (532 106 LSB) com folga de $2,0\times$ em 21 bits.
    - Saturação 100% inativa na faixa linear (0 eventos).
    - Desaturação em **1 único ciclo de clock** após sobrecarga (filtro FIR sem acumulação IIR),
      contra até 25 ciclos no CIFB.
  - Verificação e RTL (`rtl/ddsm_ef2.v`, `tb/tb_ddsm_ef2.v`, `tb/test_ddsm_ef2.py`):
    - `make lint_ef2` (Verilator 5.032 `-Wall`): 0 avisos.
    - `make run_ef2` (senoide nominal $A=0,50$, 65 536 amostras): 0 divergências.
    - `make rampa_ef2` (rampa full-scale): 0 divergências.
    - `make dc_ef2` (suíte com 10 vetores de teste, 655 360 amostras): 10 de 10 batem bit a bit.
    - Síntese Sky130 HD: 385 células (44 FFs, área 3.361,8 µm²).
      Área física **6,4% menor** que o CIFB de 2ª ordem (3.361,8 vs 3.593,0 µm²). A vantagem
      arquitetural primária do EF2 é a desaturação instantânea em 1 ciclo (zero windup) e simplicidade FIR.
    - `make cocotb_ef2`: 4 de 4 testes PASS (reset, senoide, rampa, golden Python dinâmico).
    - Controles negativos: arquivo inexistente e cabeçalho corrompido rejeitados no ciclo 0;
      inversão de bit detectada no índice exato ($i=42$).
  - Caracterização comparativa:
    - SQNR @ OSR=64 (Entrada 16 bits): **70,2 dB (11,4 bits efetivos)**.
    - Inclinação da NTF [OSR 16..512] (Entrada Float): **15,10 dB/oitava** (teo: 15,00 dB/oitava; 14,99 dB/oitava com entrada de 16 bits, atingindo 116,79 dB em OSR 512).
    - PSD com declive de 40 dB/década idêntico ao CIFB.
  - Figuras geradas: `figs/fig20_sqnr_ef2_cifb2_mash111.png`, `figs/fig21_psd_ef2_vs_cifb2.png`,
    `figs/fig22_comparativo_quatro_arquiteturas.png`.
- `le_params('ddsm_ef2')` lê o contrato do EF2.

### Verificação (RTL × golden model)

| verificação | resultado |
|---|---|
| `make` (senoide, 65 536 amostras) | 0 divergências, 0 overflows, densidade 0,500015 |
| `make dc` (5 vetores DC: 32259, −252, 16384, 10923, −32768) | 5/5, 0 divergências, 0 overflows |
| `make rampa` / `make rampa2` / `make rampa_ef2` / `make rampa3` | 0 divergências, 0 overflows em todas as arquiteturas |
| `make cocotb` / `make cocotb2` / `make cocotb_ef2` / `make cocotb3` | 4/4 PASS nas 4 arquiteturas (100% aprovados) |
| controles negativos | bit invertido detectado no índice exato; cabeçalho recusado; arquivo ausente acusado nas 4 arquiteturas |
| `make lint` / `make lint2` / `make lint_ef2` / `make lint3` | 0 avisos nas quatro arquiteturas (Verilator 5.032 `-Wall`) |
| Síntese + Pós-Layout Sky130 HD (1ª ordem) | Síntese: 169 cél., 1.447,6 µm² | Pós-layout: 5.439,0 µm² core, $f_{\max}=188{,}2\text{ MHz}$ (TT) / 116,3 (SS), 0,259 mW (165,8 pJ/conv), 0 DRC / 0 LVS |
| Síntese + Pós-Layout Sky130 HD (2ª ordem CIFB) | Síntese: 398 cél., 3.593,0 µm² | Pós-layout: 11.861,4 µm² core, $f_{\max}=173{,}7\text{ MHz}$ (TT) / 103,4 (SS), 0,522 mW (334,1 pJ/conv), 0 DRC / 0 LVS |
| Síntese + Pós-Layout Sky130 HD (2ª ordem EF) | Síntese: 385 cél., 3.361,8 µm² | Pós-layout: 11.272,1 µm² core (−5,0% vs CIFB), $f_{\max}=157{,}7\text{ MHz}$ (TT) / 96,4 (SS), 0,505 mW (323,2 pJ/conv), 0 DRC / 0 LVS |
| Síntese + Pós-Layout Sky130 HD (3ª ordem MASH) | Síntese: 660 cél., 5.353,9 µm² | Pós-layout: 19.590,0 µm² core, $f_{\max}=172{,}7\text{ MHz}$ (TT) / 102,3 (SS), 0,845 mW (540,8 pJ/conv), 0 DRC / 0 LVS |
| `make test2` (bateria completa 2ª ordem CIFB) | 0 avisos lint, 0 divergências em 9 vetores, síntese e cocotb aprovados |
| `make test_ef2` (bateria completa 2ª ordem EF) | 0 avisos lint, 0 divergências em 10 vetores, síntese e cocotb aprovados |
| `make test3` (bateria completa 3ª ordem MASH) | 0 avisos lint, 0 divergências em 10 vetores, síntese e cocotb aprovados |
| equivalência sequencial (Yosys `equiv_simple -seq 5` + `equiv_induct`) | provada a cada mudança de RTL; o controle negativo falha nos bits esperados |

## Resultados medidos no golden model

### Senoide (`ddsm1_fixo.m`, `figuras_validacao.m`)

- SNR na banda, OSR = 64, A = 0,5: **46,6 dB** (7,4 bits efetivos; modelo de ruído branco: 44,8 dB).
  *Nota sobre divergências:* o valor oficial congelado do golden model ponto fixo é **46,6 dB**; valores
  como 45,9 dB decorrem de escala com fator (FS-1) ou janelamento diferente. Para o CIFB, o valor padrão em
  A = 0,50 é **70,7 dB** (valores de 71,0/71,3 dB correspondem à amplitude ótima de pico A = 0,70).
- OSR 16 / 32 / 64 / 128 / 256 / 512 (Entrada 16 bits): 31,9 / 39,0 / 46,6 / 55,0 / 64,9 / 76,7 dB.
  Inclinação da NTF [OSR 16..512] (Entrada Float): **8,83 dB/oitava** (8,86 dB/oitava com entrada de 16 bits)
  contra 9,00 teóricos. Em OSR baixo ([16..64]), mesmo com entrada flutuante não quantizada, a inclinação é de
  7,28 dB/oitava (subindo para 9,36 dB/oitava em [32..512]), o que constitui comportamento real do modulador
  de 1ª ordem (correlação do erro de quantização de 1 bit com o sinal senoidal em OSR baixo), e não artefato.
- Excursão do acumulador: `|acc|max ≈ FS·(1+A)` para senoide e DC, com teto em
  2·FS (rampa: 65 535 LSB). Desvio máximo da fórmula: 74,6 LSB (0,12%) com
  senoide, porque as amostras do seno não caem exatamente no pico; ≤ 1 LSB com
  DC (arredondamento de d·(FS−1)). Mínimo necessário: 17 bits; com W_ACC = 18
  sobra 1 bit de margem. Overflows: zero em todos os estímulos.
- Esses números foram medidos primeiro no MATLAB e **reproduzidos no Octave**
  (`env/`) a partir de um checkout limpo e de uma imagem reconstruída do zero.

### Tons idle com entrada DC (`tons_idle_dc.m`; detalhes em `docs/tons-idle.md`)

N = 2^16, OSR = 64. Modelo de ruído branco: π²/(9·OSR³) = **−53,8 dBFS** na banda.

- **Frações exatas são silenciosas na banda.** Em 1/8, 1/4, 1/2, 5/8, 3/4 e 7/8
  exatos o ruído vai de −221,8 a −246,5 dBFS (zero numérico).
- **Os tons ficam num platô em volta da fração**, com meia-largura
  **FS/(OSR·P)**, onde P é o período do ciclo-limite (denominador de
  ρ = (1+x)/2). A raia mais baixa fica em P·|ε|/2 e cai na banda dentro do platô.

| centro | P | prevista [LSB] | medida, ruído (−/+) | medida, tom (−/+) | pico medido | pico previsto |
|---|---|---|---|---|---|---|
| 0 | 2 | 256,0 | 258 / 258 | 258 / 258 | −39,3 dBFS | −39,3 dBFS |
| 1/4 | 8 | 64,0 | 66 / 66 | 66 / 66 | −51,7 dBFS | −51,7 dBFS |
| 1/3 | 3 | 170,7 | 170 / 170 | 170 / 170 | −42,8 dBFS | −42,8 dBFS |
| 1/2 | 4 | 128,0 | 130 / 130 | 130 / 130 | −45,4 dBFS | −45,4 dBFS |
| −1 | 1 | 512,0 | — / 514 | — / 514 | −33,2 dBFS | −33,2 dBFS |
| +1 | 1 | 512,0 | 511 / — | 511 / — | −33,2 dBFS | −33,2 dBFS |

  Passo de 4 LSB (resolução da borda ±2 LSB). Janela de ±400 LSB nos centros
  internos e de 0 a 1024 LSB para dentro da faixa em ±1, onde só há um lado.
  Nos extremos não há saturação (0 ciclos).
- **Pior caso em toda a faixa:** u = 32 259 (509 LSB abaixo de +1; o simétrico
  −32 260 dá o mesmo), com **−33,2 dBFS**, 20,6 dB acima do modelo branco.
  "Toda a faixa" é inferência da regra: P = 1 é o menor período, e a altura de
  borda cresce quando P diminui.
- Sem os extremos: u = ±252, na borda do platô de x = 0, com −39,3 dBFS
  (14,5 dB acima do modelo branco).
- Panorama (200 códigos uniformes, passo ~156 LSB): mediana −70,3 dBFS. Essa
  grade **não resolve** os platôs; serve só como visão geral.

Figuras: `figs/fig6_largura_platos.png` (principal: largura medida × prevista),
`figs/fig5_platos_tons_idle.png` (zooms), `figs/fig4_tons_idle_panorama.png`.

## Próximos passos

1. **Modulador de 2ª ordem (CIFB, Boser-Wooley)**, verificado com o mesmo rigor
   da 1ª ordem e comparado diretamente com ela. Etapas, com parada ao fim de
   cada uma: (1) estrutura, coeficientes e NTF [feito]; (2) modelo em ponto flutuante e
   depois em ponto fixo [feito]; (3) campanha de estabilidade e contrato congelado
   (W_I1 = 19, W_I2 = 21, SAT = 1, |x| ≤ 0,90) [feito]; (4) RTL com core comum e filtro de laço
   trocável, e verificação bit a bit com controle negativo [feito]; (5) as mesmas
   medidas da 1ª ordem, sem adaptar (SQNR × OSR, espectro, tons idle com os
   mesmos zooms, área e frequência máxima) [feito]. O contrato da 1ª ordem não muda.
2. **Vetores de rampa** [feito]: gerados formalmente para 1ª ordem (`sim/vetores_rampa.txt`) e 2ª ordem (`sim/vetores_ddsm2_rampa.txt`); validados bit a bit em Verilog (`make rampa`, `make rampa2`) e cocotb.
3. **Migrar o testbench para cocotb** [feito]: testbenches Python assíncronos (`tb/test_ddsm1.py`, `tb/test_ddsm2.py`, `tb/Makefile`) com 4 testes por ordem (reset síncrono, vetores de senoide, vetores de rampa e comparação dinâmica contra golden model em Python); integrados no Makefile raiz (`make cocotb`, `make cocotb2`, `make test2`).
4. **Ordem 3 e as outras duas arquiteturas** (MASH 1-1-1 [feito], Error-Feedback [feito]):
   - **MASH 1-1-1** [feito]: cascata pipelinada de três moduladores de 1ª ordem (`ddsm1`) com Digital Cancellation Logic (DCL), NTF $(1 - z^{-1})^3$ e STF $z^{-3}$, estabilidade incondicional herdando os acumuladores de 18 bits de `ddsm1`, SQNR de 100,1 dB em OSR=64 (NTF 21,11 dB/oitava com entrada float), RTL (`rtl/ddsm_mash111.v`), testbenches (`make test3`, 10/10 vetores bit a bit e cocotb 4/4 PASS). Documentado em `docs/ddsm3-mash111.md`.
   - **Error-Feedback de 2ª ordem (EF2)** [feito]: modulador de 1 bit com filtro de ruído de quantização $(1 - z^{-1})^2$, coeficientes exatos em potências de 2, desaturação instantânea em 1 ciclo (zero windup), SQNR de 70,2 dB em OSR=64 (NTF 15,10 dB/oitava com entrada float), síntese Sky130 HD com 385 células (3.361,8 µm², 6,4% menor que CIFB). Documentado em `docs/ddsm2-ef2.md`.

**Arquivado:** dither por LFSR. A varredura de amplitude é questão em aberto
(`docs/tons-idle.md`), e o código está no branch local `arquivo/dither-lfsr`.

## Armadilhas já identificadas

- **Amostragem coerente na FFT.** O tom precisa de um número inteiro e primo de
  ciclos na janela. Sem isso o vazamento cobre o piso de ruído e o SNR sai alto
  e falso.
- **SNR com entrada DC não tem tom.** `snr_banda.m` soma o sinal nos bins do
  tom (K±3) e exclui o bin 0. Com DC use `snr_banda_dc.m`: sinal = x²; ruído =
  potência de y − x na banda **incluindo o bin 0**; Hann normalizada por N·Σw²;
  soma bilateral (DC c → c², seno A → A²/2).
- **Não esperar tons *nas* frações simples.** Eles ficam num platô de
  ±FS/(OSR·P) em volta: 64 a 512 LSB para P = 8 a 1.
- **Grade de varredura mais grossa que o platô produz aliasing.** Use zooms com
  passo bem menor que FS/(OSR·P) em torno das frações.
- **Detector de borda: primeira queda (> 10 dB, andando para fora), não a
  maior.** Fora dos platôs há pontos isolados muito silenciosos (outras frações
  exatas) cuja queda é maior que a da borda.
- **"Tom dominante" não é o argmax.** As harmônicas m·P·|ε|/2 têm amplitudes
  quase iguais; `tom_idle.m` usa a raia mais baixa até 3 dB abaixo da máxima.
- **Somar largo antes de saturar.** Se a soma acontecer já em W_ACC bits, o
  valor dá a volta antes de a saturação vê-lo, e a lógica nunca atua.
- **Realimentação vale ±FS, não ±1 LSB.** Erro clássico na passagem de ponto
  flutuante para ponto fixo.
- **Reset síncrono precisa de bordas de clock** antes de ser solto, senão os
  registradores ficam em `x`.
- **Latência de 1 ciclo** já é absorvida pelo testbench; não aplicar
  deslocamento adicional.
- **Número duplicado em dois lugares.** Já causou o `din.hex` ausente e o
  GUARD = 3 no modelo contra 2 no RTL. Parâmetros só em `rtl/ddsm1_params.vh`;
  formato dos vetores só em `grava_vetores.m`; laço só em `ddsm1.m`. Não
  reintroduzir cópias.

## Rodar o golden model sem MATLAB

Não há MATLAB na máquina de desenvolvimento. Os `.m` rodam sem alteração no
Octave 8.4, numa imagem Docker construída a partir do repo:

- `env/Dockerfile`: Ubuntu 24.04 com `octave` e `octave-signal` em versões
  fixas, mais gnuplot, ghostscript e fontes. `make imagem-octave` constrói a
  imagem `ddsm-octave:local`. As versões usadas nas medidas registradas estão
  em `env/versoes.txt`.
- `env/octave.sh <comando>`: roda um comando na imagem, com o repo montado em
  `/work` e diretório de trabalho `model/`. Antes do comando, carrega
  `env/octave/octave_init.m` (`pkg load signal` para `hann`, gnuplot sem
  display e os substitutos de `xline` e `yline` em `env/octave/`).
- Os scripts do projeto continuam MATLAB puro. `env/octave/` só entra no path
  do Octave. Em figuras novas, use só `plot`/`print` (o Octave não tem `xline`
  nem `yline` nem `exportgraphics`) e títulos de uma linha (títulos em cell array quebram
  no gnuplot).
- `tons_idle_dc.m` leva ~15 min. As figuras 5 e 6 saem do `.mat` por
  `figura_platos.m`, sem refazer a simulação.
- **Cópia de trabalho no WSL:** o WSL não monta o disco C:. Os comandos rodam
  em `~/CI/ddsm-sigma-delta`, recriada com
  `git -c core.autocrlf=false archive HEAD | tar -x` a partir do repo, mais os
  arquivos em edição. Não editar lá: ela não é um clone, e o que for mudado
  nela se perde.

## Gestão

Quadro Trello "SigmaDelta Digital CI Amazônia", 6 épicos. Este trabalho cobre os
cards 2.2 (golden model error-feedback), 3.1/3.2/3.3 (RTL) e 4.1 (comparação
bit-exata, concluída).
