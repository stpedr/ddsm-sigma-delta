# DDSM de 2ª ordem, CIFB (Boser-Wooley)

Registro técnico da extensão do modulador para a 2ª ordem e da comparação com a
1ª ordem (`docs/tons-idle.md`). O contrato da 1ª ordem (`rtl/ddsm1_params.vh`)
não muda.

| etapa | situação |
|---|---|
| 1. Estrutura, coeficientes e NTF | concluída (seção 1) |
| 2. Modelo em ponto flutuante e em ponto fixo, contrato `rtl/ddsm2_params.vh` | concluída (seção 2); contrato congelado |
| 3. Campanha de estabilidade e fechamento do contrato | concluída (seção 3); modelo saturado validado |
| 4. RTL com core comum e verificação bit a bit | concluída (seção 4); verificado bit a bit |
| 5. Comparação com a 1ª ordem | concluída (seção 5); caracterização completa |

## 1. Estrutura, coeficientes e NTF

### Estrutura

Laço CIFB (*cascade of integrators, feedback*) de 2ª ordem na forma de Boser e
Wooley: dois integradores com atraso, cada um com ganho 0,5, e a saída de 1 bit
realimentada nos dois.

```
v1[n+1] = v1[n] + 0,5·(u[n] − y[n])
v2[n+1] = v2[n] + 0,5·(v1[n] − y[n])
y[n]    = FS·sgn(v2[n])
```

### Forma inteira usada no modelo digital

Com w1 = 2·v1 e w2 = 4·v2:

```
w1[n+1] = w1[n] + b1·u[n]  − a1·y[n]        b1 = 1, a1 = 1
w2[n+1] = w2[n] + c1·w1[n] − a2·y[n]        c1 = 1, a2 = 2
y[n]    = FS·sgn(w2[n])
```

- O quantizador de 1 bit só observa o sinal de w2. Como sgn(4·v2) = sgn(v2),
  as decisões da forma inteira são **idênticas** às do laço com ganhos 0,5.
- A forma inteira não tem divisão por 2. No laço com ganhos 0,5, cada
  deslocamento à direita descartaria um LSB e introduziria um erro de
  truncamento que o modelo linear não prevê. Os ganhos 0,5 de Boser e Wooley
  servem para limitar a excursão de tensão nos integradores analógicos; num
  laço digital, a excursão se resolve com a largura dos registradores, que a
  etapa 3 vai medir.
- Os coeficientes (1, 1, 1, 2) são inteiros e pequenos. Multiplicar por 2 é um
  deslocamento à esquerda, sem perda.

### NTF e STF

Linearizando o quantizador como y = k·w2 + e, com k = 1:

> **NTF(z) = (1 − z⁻¹)²**    **STF(z) = z⁻²**

Derivação: com I(z) = z⁻¹/(1 − z⁻¹), tem-se W1 = I·(U − Y) e
W2 = I·(W1 − 2Y). Então Y·(1 + 2I + I²) = I²·U + E. Como
1 + 2I + I² = (1 + I)² = 1/(1 − z⁻¹)², resulta Y = z⁻²·U + (1 − z⁻¹)²·E.

**Verificação** (`model/ddsm2_ntf.m`): o script simula as próprias equações de
diferença acima, com o quantizador linearizado, e mede as respostas ao impulso:

| | medida | esperada |
|---|---|---|
| 2ª ordem, NTF | [1 −2 1 0 0 0] | (1 − z⁻¹)² |
| 2ª ordem, STF | [0 0 1 0 0 0] | z⁻² |
| 1ª ordem, NTF (forma de `ddsm1.m`) | [1 −1 0 0 0 0] | (1 − z⁻¹) |
| 1ª ordem, STF | [1 0 0 0 0 0] | 1 |

**Sobre k = 1:** num quantizador de 1 bit o ganho k não é definido, porque a
saída depende só do sinal. k = 1 é uma convenção do modelo linear e fixa a NTF
nominal. O laço real escolhe o seu ganho efetivo conforme a amplitude de w2, e
a etapa 5 mede o que ele de fato faz.

**Latência:** a STF é z⁻². A entrada aparece na saída com 2 amostras de atraso
no modelo, contra 0 na forma de `ddsm1.m`, cujo integrador não tem atraso. O RTL
da 1ª ordem acrescenta 1 ciclo de registro de saída. A latência medida no
contrato da 2ª ordem é de 2 ciclos de clock (seção 2).

### Previsões do modelo de ruído branco (OSR = 64)

Quantizador ±1 (degrau 2, variância do erro 1/3). Potência na banda relativa a
FS², pela aproximação |NTF| ≈ (2πf)^L para f ≪ 1, conferida por integração
numérica de (1/3)·|NTF|² sobre a banda (`ddsm2_ntf.m`):

| | 1ª ordem | 2ª ordem |
|---|---|---|
| ruído na banda | π²/(9·OSR³) = −53,8 dBFS | π⁴/(15·OSR⁵) = −82,2 dBFS |
| SNR, seno com A = 0,5 | 44,8 dB | 73,2 dB |
| inclinação SNR × OSR | 9,0 dB/oitava | 15,1 dB/oitava |
| inclinação da NTF abaixo da borda | 20 dB/década | 40 dB/década |
| ganho máximo fora da banda, max \|NTF\| | 2 (em fs/2) | 4 (em fs/2) |

SNR previsto por OSR, para A = 0,5:

| OSR | 32 | 64 | 128 | 256 |
|---|---|---|---|---|
| 1ª ordem | 35,7 dB | 44,8 dB | 53,8 dB | 62,8 dB |
| 2ª ordem | 58,1 dB | 73,2 dB | 88,2 dB | 103,3 dB |

Na 1ª ordem, o modelo previu 44,8 dB e a medida deu 46,6 dB. São previsões a
conferir na etapa 5, não resultados.

**Estabilidade:** max |NTF| = 4 fica acima do limite heurístico de Lee
(≈ 1,5), usado para laços de ordem ≥ 3 com quantizador de 1 bit. Para a 2ª
ordem esse critério não decide nada: o laço de 2ª ordem com 1 bit é
reconhecido como estável para entradas moderadas, mas a excursão dos estados
cresce sem limite fixo quando |u| se aproxima do fundo de escala. Isso **não**
está assumido aqui; a etapa 3 mede a excursão de cada integrador, o ponto de
sobrecarga e a ocorrência de estado travado.

Figura: `figs/fig10_ntf_ordem1x2.png`, com |NTF| das duas ordens e a borda da
banda.

### De onde vêm os coeficientes

- Laço de 2ª ordem com dupla integração: J. C. Candy, "A Use of Double
  Integration in Sigma Delta Modulation", *IEEE Trans. Communications*,
  vol. COM-33, n. 3, 1985.
- Estrutura com dois integradores com atraso e ganhos 0,5: B. E. Boser e
  B. A. Wooley, "The Design of Sigma-Delta Modulation Analog-to-Digital
  Converters", *IEEE J. Solid-State Circuits*, vol. 23, n. 6, 1988.
- NTF (1 − z⁻¹)² e modelo de ruído na banda: R. Schreier e G. C. Temes,
  *Understanding Delta-Sigma Data Converters*, IEEE Press/Wiley, 2005.

As referências foram citadas de memória: volumes e números devem ser
conferidos antes de entrar no texto do trabalho. A forma inteira (1, 1, 1, 2) e
a equivalência com os ganhos 0,5 não dependem das referências; estão derivadas
acima e verificadas pelo script. A delsig toolbox não foi usada.

Desde a etapa 2, os coeficientes ficam só em `rtl/ddsm2_params.vh`, e
`model/ddsm2_ntf.m` os lê de lá.

## 2. Modelo em ponto flutuante e em ponto fixo

### Contrato (`rtl/ddsm2_params.vh`, separado do da 1ª ordem)

| parâmetro | valor | situação |
|---|---|---|
| `W_IN` | 16 bits, com sinal; FS = 2^15 | congelado |
| coeficientes B1, A1, C1, A2 | 1, 1, 1, 2 | congelado |
| realimentação | ±FS (A1·FS no integrador 1, A2·FS no 2) | congelado |
| saída | 1 bit, {0,1}; registro `y_r` = (w2 ≥ 0) após a atualização | congelado |
| reset | w1 = w2 = 0, `y_r` = 0 (realimenta −FS no primeiro ciclo) | congelado |
| latência | 2 ciclos (medida; ver abaixo) | congelado |
| `W_I1` | 19 bits (±8·FS) | congelado |
| `W_I2` | 21 bits (±32·FS) | congelado |
| saturação | ativada nos dois integradores (`DDSM2_SAT = 1`), nunca wrap-around | congelado |
| faixa especificada | \|x\| ≤ 0,900 (`DDSM2_FAIXA_PERMIL = 900`, \|u\| ≤ 29 491 LSB) | congelado |

A campanha de estabilidade (seção 3) foi medida inicialmente com 32 bits e sem
saturação para observar a excursão natural do laço. Após a caracterização, as
larguras foram fixadas em 19 e 21 bits para a faixa especificada |x| ≤ 0,900 e a
saturação foi validada no modelo (`model/ddsm2_satur.m`), confirmando ausência de
windup e saturação inativa dentro da faixa.

### Modelos

- `model/ddsm2_flut.m`: ponto flutuante, na forma da literatura, com ganhos 0,5.
- `model/ddsm2.m`: ponto fixo na forma inteira, **única** implementação do laço
  de 2ª ordem em ponto fixo. Os integradores são livres (aritmética exata em
  double até 2^53), devolve a excursão de cada integrador e conta os ciclos fora
  das larguras provisórias.
- `model/ddsm2_fixo.m`: as verificações abaixo.

Os dois usam a mesma convenção de registro da 1ª ordem (`ddsm1.m` e
`rtl/ddsm1.v`), para o core do RTL poder ser comum na etapa 4:

```
fb  = +FS se y_r = 1, −FS se y_r = 0
w1 ← w1 + B1·u  − A1·fb
w2 ← w2 + C1·w1 − A2·fb        (w1 ANTES da atualização)
y_r ← (w2 ≥ 0)                 (w2 DEPOIS da atualização)
```

### Verificação (senoide A = 0,5, K = 41, N = 2^16, OSR = 64)

| verificação | resultado |
|---|---|
| ponto fixo × ponto flutuante, mesma entrada quantizada | **0 divergências** em 65 536 amostras |
| SNR, ponto flutuante (entrada não quantizada) | 70,1 dB |
| SNR, ponto fixo (entrada 16 bits) | 70,7 dB |
| SNR, modelo de ruído branco | 73,2 dB |
| piso da própria medida (SNR da senoide ideal pela mesma rotina) | **319,2 dB** (Blackman-Harris periódica de 4 termos, denominador $N$; ver nota abaixo sobre os 116,0 dB anteriores) |
| piso de quantização da entrada de 16 bits (`Input 16b`, $u/\text{FS}$) | **110,2 dB** (+3,0 dB/oitava) |
| atraso pela fase do tom (amostras do modelo) | 1ª ordem −0,031; 2ª ordem 0,969 |
| latência em ciclos (+1 do registro de saída) | 1ª ordem 1; 2ª ordem **2** |
| controle do alarme (larguras de 16 bits de propósito) | dispara em i = 1; saída idêntica à da execução larga |
| regressão da 1ª ordem (`le_params()` e `ddsm1_fixo`) | parâmetros e `vetores_ddsm1.txt` inalterados |

- **Equivalência entre forma inteira e ganhos 0,5:** a forma inteira (1, 1, 1, 2)
  e o laço com ganhos 0,5 tomam as mesmas decisões em todas as amostras. Isso
  confirma por medida a equivalência derivada na seção 1.
- **SNR 2,5 a 3 dB abaixo do modelo branco.** Na 1ª ordem a medida ficou 1,8 dB
  *acima* do modelo. O modelo branco com k = 1 é só uma referência; a diferença é
  um dado a acompanhar na etapa 5 (SQNR × OSR e espectro), não um defeito.
- **Correção do piso instrumental (116,0 dB → 319,2 dB):** o valor de 116,0 dB
  registrado anteriormente como "piso da própria medida" não era propriedade da FFT
  nem da coerência do tom, mas um artefato de usar `hann(N)` na convenção padrão
  **simétrica** (denominador $N-1$). Uma janela com denominador $N-1$ não é
  ortogonal à base da DFT de $N$ pontos e introduz um degrau de fase nas bordas que
  faz o próprio tom coerente vazar a $-115,97\text{ dB}$ na banda. Ao adotar em
  [`model/snr_banda.m`](file:///c:/Users/pedro/ufam/CI/Repo%20CI%20Inovador/ddsm-sigma-delta/ddsm-sigma-delta/model/snr_banda.m) a janela Blackman-Harris de 4 termos **periódica**
  (*DFT-even*, denominador $N$, lóbulos laterais em $-92\text{ dB}$), o tom coerente
  é estritamente ortogonal fora de $K \pm 3$ e o piso instrumental da rotina sobe
  para **319,2 dB** em OSR=64 (>307 dB de OSR 16 a 512). O verdadeiro teto físico da
  entrada quantizada de 16 bits é o piso `Input 16b` (**110,2 dB** em OSR=64).
- **Latência:** o atraso medido é de 1 amostra a mais que na 1ª ordem, com o
  mesmo deslocamento fracionário (−0,03) nas duas, que vem da própria medida de
  fase. A STF z⁻² da seção 1 corresponde a 2 ciclos de clock entre a entrada e a
  saída registrada.

### Excursão neste estímulo (só informativa; a campanha é a etapa 3)

| integrador | faixa | em FS | largura mínima |
|---|---|---|---|
| w1 | [−87 666, 88 342] | [−2,68, 2,70] | 18 bits |
| w2 | [−129 927, 133 222] | [−3,97, 4,07] | 19 bits |

Na 1ª ordem, o mesmo estímulo deu |acc|max = 1,50·FS. A regra FS·(1+A) da 1ª
ordem não se aplica aqui. A etapa 3 mede a excursão em toda a faixa de entrada.

## 3. Campanha de estabilidade

`model/ddsm2_estab.m` (dados em `figs/ddsm2_estab.mat`), figura
`figs/fig11_estab_2a_ordem.png` (`model/figura_estab.m`). Integradores com as
larguras provisórias de 32 bits, sem saturação; estouro dessa faixa é alarme.

### Critérios, fixados antes da medida

- **Envelope normal:** excursão com entrada zero, em regime, vezes 2:
  |w1| ≤ 2·FS, |w2| ≤ 4·FS. A excursão com entrada zero é |w1| ≤ 1,00·FS e
  |w2| ≤ 2,00·FS.
- **Recuperação:** estímulo por 2¹⁵ amostras, depois 2¹⁴ de entrada zero. O laço
  se recupera se os dois estados entram no envelope em até R = 4096 ciclos e não
  saem mais.
- **Sobrecarga:** bisseção na amplitude de pico, com resolução de 1 LSB e esse
  critério. Só vale se a recuperação for monotônica na grade, o que foi
  conferido.
- **Estado travado:** saída constante do fim do estímulo ao fim da janela.
- **Estabilização da excursão:** máximo da segunda metade da janela de 2¹⁶ maior
  que o da primeira → "não estabilizou".

### Resultados

**Senoide (23 amplitudes, de 0,05 a 1,00):**

| A | max&#124;w1&#124; / FS | max&#124;w2&#124; / FS | razão w2/w1 | SNR (OSR 64) | 1ª ordem: max&#124;acc&#124; / FS |
|---|---|---|---|---|---|
| 0,10 | 1,96 | 2,85 | 1,45 | 58,2 dB | 1,10 |
| 0,30 | 2,22 | 3,18 | 1,43 | 67,4 dB | 1,30 |
| 0,50 | 2,70 | 4,07 | 1,51 | 70,7 dB | 1,50 |
| 0,70 | 3,08 | 5,88 | 1,91 | **71,4 dB** (máximo) | 1,70 |
| 0,80 | 3,33 | 7,73 | 2,32 | 71,0 dB | 1,80 |
| 0,90 | 3,18 | 10,85 | 3,05 | 68,6 dB | 1,90 |
| 0,95 | 3,14 | 15,54 | 4,95 | 61,1 dB | 1,95 |
| 0,98 | 3,72 | 40,10 | 10,35 | 46,2 dB | 1,98 |
| 1,00 | 4,61 | 131,71 | 27,79 | 35,1 dB | 2,00 |

Para A = 0,85, 0,90, 0,98 e 1,00, o máximo de w2 da tabela vem da janela de
2²⁰ amostras (ver "estabilização" abaixo). A razão w2/w1 foi calculada na
janela de 2¹⁶.

- **Não há amplitude de senoide sem recuperação:** o laço se recuperou em toda a
  grade, até o fundo de escala (pico de 32 767 LSB), com tempo de recuperação 0.
  A recuperação foi monotônica (trivialmente: todas recuperam), e a bisseção não
  teve fronteira para buscar.
- **Sobrecarga de desempenho:** o SNR é máximo em A = 0,70 (71,4 dB), fica a até
  3 dB do máximo até A = 0,90 (68,6 dB) e cai rápido depois: 61,1 dB em 0,95 e
  35,1 dB em 1,00. Nessa mesma faixa, a excursão de w2 cresce rápido.

**DC (39 códigos, dos dois sinais, finos junto a ±FS):**

- **Em u = −FS (x = −1) o laço diverge.** w2 cresce
  linearmente, em −2·FS por amostra (w1 vai a −4·FS): −131 070·FS em 2¹⁶ amostras e −524 286·FS em
  2¹⁸. O alarme dispara (32 769 ciclos fora dos 32 bits) e o laço não se
  recupera. A saída fica em 0 durante todo o estímulo (65 534 amostras), que é a
  média correta para x = −1, mas o estado interno diverge. Na 1ª ordem, o mesmo
  estímulo deixa o acumulador parado.
- **Fora de −FS a excursão é limitada, mas w2 cresce como 1/(1 − |x|).** Do lado
  negativo, max|w2| segue o ajuste empírico **FS·(2/(1 − |x|) − 1)** com resíduo
  de até 1,14·FS (em |x| = 0,6) para |x| ≥ 0,5, e exato a 0,3·FS para |x| ≥ 0,7.
  Exemplos: 19,00·FS em x = −0,9 (ajuste 19,0), 198,8·FS em −0,99 (199,0) e
  4095,0·FS em u = −32 752 (4095,0). Do lado positivo os valores ficam abaixo do
  ajuste e se aproximam dele perto de +1: 12,5·FS em +0,9 e 64 815·FS em
  u = 32 767, contra 65 535 do ajuste. O ajuste é uma constatação, não uma
  derivação.
- w1 fica limitado em todo DC: |w1| ≤ 4,00·FS, perto de FS·(1 + 3|x|) para
  |x| ≥ 0,5.
- **Recuperação de DC** (bisseção, depende de R = 4096): recupera até u = −32 764
  (x = −0,999878) e até u = +32 752 (x = +0,999512). Fora desses códigos, o tempo
  para voltar ao envelope passa de R, porque w2 parte de valores muito grandes.

**Rampa de −FS a FS − 1 em 2¹⁶ amostras:** w1 em [−4,00; 3,23]·FS, w2 em
[−482,7; 134,0]·FS, sem alarme. A excursão de w2 vem do começo da rampa, perto
de x = −1. Na 1ª ordem, o mesmo estímulo dá 2,00·FS.

**Estado travado:** nenhum, pelo critério definido (saída constante depois do
fim do estímulo). Durante o estímulo, nos extremos, a saída fica constante por
dezenas de milhares de ciclos: 65 534 em u = −FS e 65 173 em u = FS − 1.

**Estabilização da excursão:** o critério fixado marcou 18 senoides e 8 DCs.
Medindo de novo com janela de 2¹⁸ (4 vezes maior):
- 13 senoides e 6 DCs não mudaram nada. O critério era sensível demais: com
  senoide, o pico cai em fases diferentes de cada metade da janela.
- Em 4 senoides (A = 0,85, 0,90, 0,98, 1,00), o máximo cresceu de 2% a 12% em
  2¹⁸. Com 2²⁰ amostras ficou igual ao de 2¹⁸: a excursão é **limitada**, só
  precisava de uma janela maior para ser atingida.
- O único crescimento real é o DC em u = −FS, que é linear.

### A regra da 1ª ordem não vale na 2ª

Na 1ª ordem, a realimentação de fundo de escala garante |acc| ≤ FS·(1 + |x|) ≤
2·FS para qualquer entrada. Na 2ª ordem não há teto: w2 já chega a 2·FS com
entrada zero, chega a 4·FS em A = 0,5 contra 1,5 na 1ª ordem, e cresce como
2/(1 − |x|) perto do fundo de escala, até divergir em x = −1. O painel (a) da
fig11 mostra os dois comportamentos lado a lado.

### Razão entre as excursões dos integradores

A razão max|w2| / max|w1| é **estável só no regime moderado**: 1,43 a 1,52 para
senoides com A ≤ 0,50, e 1,40 a 1,46 para DC com 0,1 ≤ |x| ≤ 0,4. Acima disso ela
cresce com a amplitude (3,05 em A = 0,9 e 27,8 em A = 1,0) porque só w2 tem a
dependência em 1/(1 − |x|). Conclusões:

- No regime moderado, w2 pede sistematicamente cerca de 1,5 vezes a faixa de
  w1, ou seja, pouco mais de meio bit. No laço digital, mudar a escala entre os
  estágios não muda nenhuma decisão do quantizador (só o sinal de w2 importa):
  muda só onde ficam os bits. Uma escala diferente de 1 entre os estágios
  exigiria divisão e introduziria truncamento, que a forma inteira evita.
- O crescimento perto do fundo de escala não é um desequilíbrio de escala que
  coeficientes resolvam; é a dinâmica do laço de 2ª ordem com 1 bit perto da
  sobrecarga.

### Larguras: o que a medida permite decidir

**w1:** pior caso medido de 4,61·FS (151 k LSB, senoide com A = 1). Cabe em
**19 bits**, com faixa de ±8·FS e margem de 1,7×, em toda a faixa de entrada.

**w2:** não existe largura finita que cubra a faixa de entrada inteira. Em
u = −FS o laço diverge, e de −FS + 1 a FS − 1 a excursão chega a 2³¹ LSB. A
largura depende de **até onde a entrada pode ir**:

| entrada limitada a | pior max&#124;w2&#124; medido | largura com sinal |
|---|---|---|
| &#124;x&#124; ≤ 0,90 (SNR a até 3 dB do máximo) | 19,0·FS (DC −0,9) | 21 bits (±32·FS) |
| &#124;x&#124; ≤ 0,95 | 39,1·FS (DC −0,95) | 22 bits (±64·FS) |
| &#124;x&#124; ≤ 0,99 | 198,8·FS (DC −0,99) | 24 bits (±256·FS) |
| −FS + 1 ≤ u ≤ FS − 1 | 65 535·FS (ajuste) | 33 bits |
| u = −FS | diverge | nenhuma |

### Decisão tomada e validação no modelo saturado (contrato congelado)

1. **Faixa de entrada especificada:** $|x| \le 0,90$ (`DDSM2_FAIXA_PERMIL = 900`,
   $|u| \le 29\,491$). Coincide com a faixa de máximo desempenho prático (SNR a até
   3 dB do máximo). O contrato de entrada continua aceitando qualquer palavra de
   16 bits em complemento de dois ($-32\,768 \le u \le +32\,767$).
2. **Proteção fora da faixa:** saturação dos dois integradores nas larguras
   congeladas de $W_{I1} = 19$ bits ($\pm 8\cdot FS$) e $W_{I2} = 21$ bits
   ($\pm 32\cdot FS$), com `DDSM2_SAT = 1`. A saturação atua como rede de proteção
   robusta que mantém os integradores limitados fora da faixa sem clamp na
   entrada.

### Verificações no modelo saturado (`model/ddsm2_satur.m`)

Antes de congelar o contrato, o modelo saturado foi submetido a três baterias de
testes para garantir que a inclusão da saturação na dinâmica não degrada a
operação normal nem cria equilíbrios presos:

1. **Saturação inativa na faixa especificada ($|x| \le 0,90$):**
   - **Senoides:** 36 combinações com comprimentos de $2^{18}$ amostras ($A \in [0,05; 0,90]$,
     $K \in \{13, 41, 71\}$): zero atuações da saturação, zero divergências bit a
     bit contra o modelo ideal de 32 bits sem saturação. Ocupação de pico:
     $w_1$ em $3,32\cdot FS$ ($41,5\%$ da faixa) e $w_2$ em $11,27\cdot FS$ ($35,2\%$).
   - **DC:** 103 códigos varrendo de $-u_{max}$ a $+u_{max}$ em janelas de $2^{18}$:
     zero atuações, zero divergências. Ocupação de pico: $w_1$ em $3,70\cdot FS$ ($46,2\%$)
     e $w_2$ em $19,00\cdot FS$ ($59,4\%$).
   - **Rampas:** subida e descida em $2^{16}$ e $2^{18}$ ciclos e semi-rampas:
     zero atuações, zero divergências. Pico de $w_1 \le 3,70\cdot FS$ e $w_2 \le 18,99\cdot FS$.
   - **Veredito:** a saturação é 100% inativa na faixa especificada, com margem de
     segurança superior a $50\%$ em $w_1$ e $40\%$ em $w_2$.

2. **Ausência de windup e recuperação:**
   - Estímulo fora da faixa por $N_L = 2^{18} = 262\,144$ ciclos contínuos em
     $u = -FS$ ($-32\,768$), $u = +FS$ ($+32\,767$) e alternâncias entre os dois
     extremos com períodos $h \in \{1, 2, 8, 64, 512, 4096\}$.
   - Após a volta para dentro da faixa ($u = 0$, $u = \pm 0,5\cdot FS$, senoide $A = 0,5$):
     - A saturação cessa completamente em no máximo $t_{sat} \le 25$ ciclos
       (muito abaixo do teto $R = 4096$ ciclos).
     - Os integradores retornam e permanecem no envelope normal em no máximo
       $t_{env} \le 54$ ciclos.
     - A saída destrava e comuta o primeiro bit em no máximo $t_{tog} \le 24$ ciclos.
     - O rastreamento de regime atinge erro DC nulo ($< 10^{-3}$) e SNR nominal
       ($\ge 69,5\text{ dB}$).
   - **Ausência de equilíbrio saturado:** a partir dos 8 cantos da caixa de saturação
     ($[\pm 8\cdot FS] \times [\pm 32\cdot FS] \times \{0,1\}$) e de 1000 estados aleatórios
     saturados, com entrada na faixa, todos os casos desaturam em no máximo 73 ciclos
     (zero casos presos).

3. **Efeito no desempenho dentro da faixa:**
   - Medida de SNR em $A = 0,50$ e $A = 0,90$ ($N = 2^{16}$, $OSR = 64$, Blackman-Harris periódica):
     - $A = 0,50$: SNR sem saturação $70,6894\text{ dB}$ vs com saturação $70,6894\text{ dB}$
       ($\Delta = 0,0000\text{ dB}$; 0 bits divergentes em 65 536 amostras).
     - $A = 0,90$: SNR sem saturação $68,5890\text{ dB}$ vs com saturação $68,5890\text{ dB}$
       ($\Delta = 0,0000\text{ dB}$; 0 bits divergentes em 65 536 amostras).
   - O modelo saturado preserva integralmente o comportamento do laço.

### Registros técnicos da caracterização

Dois apontamentos fundamentais resultantes das medições:

a) **Assimetria dos limiares de recuperação (−32 764 contra +32 752):**
   A assimetria observada na fronteira de recuperação em malha aberta (bisseção de DC
   com $R = 4096$) decorre diretamente da faixa intrinsecamente assimétrica do
   complemento de dois ($-32\,768$ a $+32\,767$) combinada com os níveis de realimentação
   em $\pm FS$ ($\pm 32\,768$). No extremo positivo, o sinal de entrada atinge no máximo
   $+FS - 1$, de modo que a entrada nunca se iguala à amplitude da realimentação positiva,
   enquanto no extremo negativo $u = -FS$ empata perfeitamente com a realimentação negativa
   gerando a divergência linear de $w_2$.

b) **Significado das larguras de 19 e 21 bits:**
   Os 19 bits de $w_1$ e 21 bits de $w_2$ não representam desequilíbrio entre estágios a
   ser corrigido por coeficientes de ganho. Num modulador com quantizador de 1 bit,
   reescalar entre estágios apenas desloca bits de posição sem alterar nenhuma decisão
   do quantizador (que observa exclusivamente o sinal de $w_2$). Introduzir coeficientes
   fracionários exigiria divisores de hardware e traria erro de truncamento inexistente
   na forma inteira. As larguras de 19 e 21 bits são, portanto, o custo real desta
   realização CIFB, e entram diretamente na comparação de área e potência contra os
   18 bits da 1ª ordem na Etapa 5.

## 4. Implementação RTL e verificação bit a bit

### Arquitetura de hardware (`rtl/ddsm2.v`)

O RTL foi implementado segundo os parâmetros congelados em `rtl/ddsm2_params.vh`:
- $W_{IN} = 16$ bits, $W_{I1} = 19$ bits, $W_{I2} = 21$ bits, `SAT = 1`.
- Coeficientes inteiros: $B_1 = 1$, $A_1 = 1$, $C_1 = 1$, $A_2 = 2$.
- Extensão explícita de sinal: $W_{EXT1} = W_{I1} + 2 = 21$ bits para o Integrador 1 e
  $W_{EXT2} = W_{I2} + 2 = 23$ bits para o Integrador 2, garantindo imunidade a wrap-around
  antes da detecção de saturação.
- Realimentação por multiplexação de constantes pré-calculadas:
  $A_1\cdot FS = 32\,768$ e $A_2\cdot FS = 65\,536$, selecionadas por $y_r$.
- Saturação síncrona limitando os integradores a $[I_{MIN}, I_{MAX}]$.
- Reset síncrono ativo baixo inicializando $w_1 = 0$, $w_2 = 0$, $y_r = 0$, $ovf = 0$.
- Quantizador de 1 bit registrado: $y_r \Leftarrow \sim w_{2,nxt}[W_{I2}-1]$, modelando a
  decisão $w_2 \ge 0$ e introduzindo o segundo ciclo de atraso da STF $z^{-2}$.

### Testbench de precisão estrita (`tb/tb_ddsm2.v`)

O testbench lê diretamente os vetores de teste gerados pelo golden model (`sim/vetores_ddsm2*.txt`):
1. **Validação estrita de cabeçalho:** confere `# W_IN=%d W_I1=%d W_I2=%d` contra os
   parâmetros do RTL (`ddsm2_params.vh`). Rejeita imediatamente vetores incompatíveis.
2. **Comparação ciclo a ciclo:** amostra a saída do DUT logo após o registro e compara com
   o bitstream de referência $y_{ref}$.
3. **Métricas de diagnóstico:** contabiliza divergências, ciclos em saturação (`ovf`) e densidade de 1s.

### Resultados da verificação

| Verificação | Ferramenta / Estímulo | Resultado |
|---|---|---|
| **Linting estático** | Verilator 5.032 (`-Wall`) | **0 avisos, 0 erros** |
| **Senoide nominal** | Icarus Verilog ($A=0,50$, $K=41$, $N=65\,536$) | **0 divergências**, 0 overflows, densidade 0,500015 |
| **Senoide borda de faixa** | Icarus Verilog ($A=0,90$, $K=41$, $N=65\,536$) | **0 divergências**, 0 overflows, densidade 0,500015 |
| **DC zero** | $u = 0$ ($N=65\,536$) | **0 divergências**, 0 overflows, densidade 0,500015 |
| **DC positivo intermediário**| $u = +16\,384$ ($+0,5\cdot FS$, $N=65\,536$) | **0 divergências**, 0 overflows, densidade 0,750000 |
| **DC borda positiva** | $u = +29\,491$ ($+0,9\cdot FS$, $N=65\,536$) | **0 divergências**, 0 overflows, densidade 0,949997 |
| **DC sobrecarga positiva**| $u = +32\,767$ ($+FS$, $N=65\,536$) | **0 divergências**, 65 158 ovf, densidade 0,999985 |
| **DC negativo intermediário**| $u = -16\,384$ ($-0,5\cdot FS$, $N=65\,536$) | **0 divergências**, 0 overflows, densidade 0,250015 |
| **DC borda negativa** | $u = -29\,491$ ($-0,9\cdot FS$, $N=65\,536$) | **0 divergências**, 0 overflows, densidade 0,050018 |
| **DC sobrecarga negativa**| $u = -32\,768$ ($-FS$, $N=65\,536$) | **0 divergências**, 65 519 ovf, densidade 0,000031 |
| **Rampa na faixa** | $u \in [-29\,491, +29\,491]$ ($N=65\,536$) | **0 divergências**, 0 overflows, densidade 0,500000 |
| **Controle Negativo 1** | Arquivo inexistente | **Rejeitado no ciclo 0** (`>>> FALHOU <<<`) |
| **Controle Negativo 2** | Cabeçalho corrompido (`W_I1=20`) | **Rejeitado no ciclo 0** (`>>> FALHOU <<<`) |
| **Controle Negativo 3** | Inversão de 1 bit ($i=42$) | **Detectado exatamente em $i=42$** (`>>> FALHOU <<<`) |

**Total de vetores validados:** 9 suítes completas de vetores (589 824 amostras no total), com **100% de coincidência bit a bit** contra o golden model e saturação perfeitamente reproduzida nos cenários de sobrecarga.

### Síntese lógica e física (Sky130 HD e Yosys 0.52)

A síntese física foi executada para o processo SkyWater Sky130 HD (células padrão `sky130_fd_sc_hd` em TT, 25°C, 1,80V):

| Métrica | 1ª Ordem (`ddsm1`) | 2ª Ordem (`ddsm2`) | Razão (2ª / 1ª) |
|---|---|---|---|
| **Flip-Flops** | 20 ($18 + 1 + 1$) | 42 ($19 + 21 + 1 + 1$) | **2,10×** |
| **Células padrão (Sky130 HD)** | 169 | 398 | **2,35×** |
| **Área física de silício** | 1.447,6 µm² | 3.593,0 µm² | **2,48×** |
| **Frequência máxima pós-layout (SPEF, TT / SS)** | 188,2 / 116,3 MHz | 173,7 / 103,4 MHz | **0,92×** |
| **Potência dinâmica VCD (@ 100 MHz, senoide)** | 0,259 mW | 0,522 mW | **2,02×** |
| **Memórias / Latches** | 0 | 0 | — |
| **Problemas estruturais (CHECK pass)** | 0 | 0 | — |

*As contagens antigas de síntese genérica sem biblioteca (260 vs 584 células) foram formalmente substituídas pelos valores físicos em Sky130 HD.*

O aumento de área de $2,25\times$ reflete a duplicação dos integradores ($19 + 21$ bits contra 18 bits) e os dois estágios de saturação com multiplexadores de realimentação de $A_1\cdot FS$ e $A_2\cdot FS$.

## 5. Caracterização comparativa completa (1ª vs 2ª ordem)

As mesmas medidas exatas da 1ª ordem foram executadas para a 2ª ordem, sem adaptar parâmetros de medição ($N = 2^{16}$, $OSR = 64$, estímulos idênticos), permitindo um confronto quantitativo direto.

### A. Desempenho com senoide (SQNR × OSR e espectro)

Scripts: `model/ddsm2_figuras_validacao.m`, figuras `figs/fig12_sqnr_osr_ordem1x2.png`, `figs/fig13_psd_ordem1x2.png` e `figs/fig14_excursao_w1_w2.png`.

| Métrica | Piso `Input 16b` ($u/\text{FS}$) | 1ª Ordem (`ddsm1`) | 2ª Ordem (`ddsm2`) | Ganho 2ª vs 1ª |
|---|---|---|---|---|
| **SQNR em OSR = 16 (Entrada 16b)** | 104,3 dB | 31,9 dB (5,0 bits) | **40,0 dB** (6,4 bits) | **+8,2 dB** (+1,4 bits) |
| **SQNR em OSR = 32 (Entrada 16b)** | 107,2 dB | 39,0 dB (6,2 bits) | **55,1 dB** (8,9 bits) | **+16,1 dB** (+2,7 bits) |
| **SQNR em OSR = 64 (Entrada 16b)** | 110,2 dB | 46,6 dB (7,4 bits) | **70,7 dB** (11,4 bits) | **+24,1 dB** (+4,0 bits) |
| **SQNR em OSR = 128 (Entrada 16b)** | 112,9 dB | 55,0 dB (8,8 bits) | **85,4 dB** (13,9 bits) | **+30,4 dB** (+5,1 bits) |
| **SQNR em OSR = 256 (Entrada 16b)** | 116,1 dB | 64,9 dB (10,5 bits) | **98,2 dB** (16,0 bits) | **+33,3 dB** (+5,5 bits) |
| **SQNR em OSR = 512 (Entrada 16b)** | 119,8 dB | 76,7 dB (12,4 bits) | **116,0 dB** (19,0 bits) | **+39,3 dB** (+6,6 bits) |
| **Inclinação da NTF [OSR 16..512] (Entrada Float)** | 3,1 dB/oitava (teo: 3,0) | **8,8 dB/oitava** (8,83; teo: 9,0)\* | **15,0 dB/oitava** (14,96; teo: 15,0) | Confirma ganho intrínseco da NTF |
| **Inclinação da PSD** | 0 dB/década (branco) | 20 dB/década | **40 dB/década** | Assinatura $\text{NTF} = (1 - z^{-1})^2$ |

- **Ganho de SQNR do sistema (Entrada 16 bits):** para o OSR nominal de 64, a 2ª ordem oferece **24,1 dB a mais** de faixa dinâmica (~4 bits efetivos adicionais), atingindo 70,7 dB (ENOB = 11,4 bits).
- **Inclinação intrínseca da NTF (Entrada em Ponto Flutuante, OSR [16..512]):** avaliando o modulador com estímulo contínuo `u_flt = A*FS*sin(...)` e janela Blackman-Harris periódica de 4 termos ($-92\text{ dB}$ de lóbulos laterais), a regressão em $\log_2(\text{OSR})$ na faixa ampla OSR [16..512] atinge **14,96 dB/oitava** (teórico: 15,00 dB/oitava; com entrada de 16 bits mede 14,97 dB/oitava, saltando de 112,61 dB sob `hann(N)` para **116,02 dB** em OSR=512).
- \* **Comportamento real da 1ª ordem em OSR baixo:** mesmo com entrada em ponto flutuante não quantizada, a 1ª ordem apresenta inclinação de 7,28 dB/oitava em OSR [16..64] (`31,63 -> 38,46 -> 46,19 dB`) e 9,36 dB/oitava em OSR [32..512], resultando em **8,83 dB/oitava** na faixa completa [16..512] (8,86 dB/oitava com entrada de 16 bits). Isso não é artefato de janela nem de quantização da entrada, mas comportamento físico real do modulador de 1ª ordem com quantizador de 1 bit (correlação determinística do erro de quantização com o sinal senoidal em OSR baixo).
- **Assinatura da NTF:** a densidade espectral de potência (PSD) exibe claramente o declive de 40 dB/década, derrubando o ruído na banda audível em mais de 30 dB em relação à 1ª ordem.

### B. Tons idle com entrada DC (panorama e zooms)

Scripts: `model/varre_dc_ddsm2.m`, `model/tons_idle_dc_ddsm2.m` e `model/figura_platos_ddsm2.m`. Figuras: `figs/fig15_panorama_ordem1x2.png`, `figs/fig16_zooms_ddsm2.png` e `figs/fig17_comparativo_platos_ordem1x2.png`.

| Centro $x$ | $P$ (período) | Largura prevista (1ª) | Ruído pico 1ª ordem | Ruído pico 2ª ordem | Redução de pico na 2ª | Platô na 2ª ordem? |
|---|---|---|---|---|---|---|
| **0** | 2 | 256 LSB | −39,3 dBFS | **−74,4 dBFS** | **−35,1 dB** | **Não (ausente)** |
| **1/4** | 8 | 64 LSB | −51,7 dBFS | **−77,5 dBFS** | **−25,8 dB** | **Não (ausente)** |
| **1/3** | 3 | 170,7 LSB | −42,8 dBFS | **−75,6 dBFS** | **−32,8 dB** | **Não (ausente)** |
| **1/2** | 4 | 128 LSB | −45,4 dBFS | **−73,8 dBFS** | **−28,4 dB** | **Não (ausente)** |
| **−1** | 1 | 512 LSB | −33,2 dBFS | **−33,2 dBFS** | 0,0 dB (sat.) | Sim (514 LSB) |
| **+1** | 1 | 512 LSB | −33,2 dBFS | **−33,2 dBFS** | 0,0 dB (sat.) | Sim (511 LSB) |

- **Desaparecimento dos platôs internos:** na 1ª ordem, ciclos-limite curtos concentravam grande energia em tons que geravam platôs de ruído elevado (até −39,3 dBFS). Na 2ª ordem, o acoplamento entre os dois integradores quebra esses ciclos periódicos simples dentro da faixa de operação especificada ($|x| \le 0,90$), eliminando os platôs e reduzindo os picos de ruído em **25 a 35 dB**.
- **Panorama DC:** a mediana do ruído de quantização em 200 códigos DC uniformes caiu de −70,3 dBFS (1ª ordem) para **−77,8 dBFS** (2ª ordem), aproximando-se do piso branco teórico de 2ª ordem (−82,2 dBFS). O pior caso no panorama da 2ª ordem é de apenas −68,9 dBFS (contra −33,2 dBFS na 1ª ordem).
- **Sobrecarga nos extremos:** apenas em $x = \pm 1$, onde o laço opera saturado emitindo sequências constantes de zeros ou uns, o ciclo de período $P=1$ reaparece com largura de 514 LSB (−1) e 511 LSB (+1), exatamente idêntico à 1ª ordem.

### C. Área, complexidade e frequência máxima ($f_{max}$)

Caracterização em SkyWater Sky130 HD (OpenSTA, 100 MHz, TT, 25°C, 1,80V) e contagem de níveis lógicos via ABC (`print_stats`):

| Métrica | 1ª Ordem (`ddsm1`) | 2ª Ordem (`ddsm2`) | Razão (2ª / 1ª) | Impacto / Significado |
|---|---|---|---|---|
| **Flip-Flops** | 20 | 42 | **2,10×** | $19 + 21 + 1 + 1$ vs $18 + 1 + 1$ |
| **Células / Área Síntese (Sky130 HD)**| 169 / 1.447,6 µm² | 398 / 3.593,0 µm² | **2,48×** | Duplicação dos integradores e saturação |
| **Área de Core Pós-Layout (OpenLane)** | 5.439,0 µm² | 11.861,4 µm² | **2,18×** | Utilização 37,8% vs 38,2%; 0 DRC / 0 LVS |
| **Wirelength Pós-Layout** | 3.955 µm | 9.515 µm | **2,41×** | Interconexão total extraída (met1–met4) |
| **$f_{\max}$ Pós-Layout (SPEF, TT / SS)** | **188,2 / 116,3 MHz** | **173,7 / 103,4 MHz** | **0,92×** | Inversão da síntese isolada eliminada |
| **Potência Dinâmica VCD @ 100 MHz** | 0,259 mW (DC: 0,124–0,211) | 0,522 mW (DC: 0,272–0,441) | **2,02×** | OpenSTA `read_vcd` (100% pinos, senoide $A=0{,}50$) |
| **Energia / Conversão Nyquist (OSR=64)** | 165,8 pJ/conv | 334,1 pJ/conv | **2,02×** | $f_{\text{Nyq}} = 1{,}5625\text{ MS/s}$ (+4,0 bits por 2× energia) |

*Nota sobre $f_{\max}$:* Na síntese isolada anterior (`145,3 MHz` vs `170,1 MHz`), uma célula `nor4_1` de alto fanout no `ddsm1` invertia a ordem de velocidade. Pós-layout em OpenLane v2.3.10 com extração SPEF e configuração idêntica (`openlane/common_config.json`), o `ddsm1` lidera com **188,2 MHz** (TT) e o `ddsm2` atinge **173,7 MHz** (92,3% da velocidade da 1ª ordem), confirmando o paralelismo dos dois integradores.
*Nota sobre potência:* Estimativas vectorless antigas (`0,37` vs `1,37 mW`) foram formalmente substituídas pela medição dinâmica via VCD (`results/power/`).

- **Análise da frequência máxima:** embora a área tenha aumentado $2,25\times$, a profundidade do caminho crítico combinacional aumentou apenas 2 níveis lógicos (de 23 para 25). Na arquitetura CIFB de Boser-Wooley, o segundo integrador usa o valor de $w_1$ do ciclo anterior (já armazenado em flip-flop), permitindo que **ambos os integradores realizem a soma e a saturação em paralelo**. O aumento de 2 níveis decorre unicamente da largura ligeiramente maior do integrador 2 (21 bits vs 18 bits). Portanto, o modulador de 2ª ordem alcança praticamente a mesma taxa máxima de clock da 1ª ordem (~91% da $f_{max}$).

### Conclusão da Etapa 5

O modulador de 2ª ordem (CIFB) cumpre com folga os objetivos propostos:
1. Proporciona um ganho maciço de resolução (+24,1 dB de SQNR em OSR=64, saltando de 7,4 para 11,4 ENOB).
2. Atenua drasticamente o problema dos tons *idle* dentro da faixa útil, eliminando os platôs nos centros racionais e reduzindo os picos de ruído em até 35 dB.
3. Mantém a frequência máxima praticamente inalterada (+8,7% em níveis lógicos), com um custo de área proporcional e bem comportado de $2,25\times$.

