"""
test_ddsm1.py — Testbench cocotb para o modulador DDSM de 1a ordem.

Executa:
1. Teste de reset síncrono.
2. Comparação ciclo a ciclo com os vetores de referência gerados pelo golden model
   (sim/vetores_ddsm1.txt e sim/vetores_rampa.txt).
3. Verificação com modelo dourado embutido em Python sobre estímulos dinâmicos.
"""

import os
from pathlib import Path
import cocotb
from cocotb.clock import Clock
from cocotb.triggers import RisingEdge, FallingEdge, Timer


def parse_header(filepath):
    """Lê parâmetros W_IN e W_ACC do cabeçalho do arquivo de vetores."""
    with open(filepath, "r") as f:
        first_line = f.readline().strip()
    # Formato: # W_IN=16 W_ACC=18 N=65536 ...
    params = {}
    for token in first_line.replace("#", "").split():
        if "=" in token:
            k, v = token.split("=")
            try:
                params[k] = int(v)
            except ValueError:
                params[k] = v
    return params


def read_vectors(filepath):
    """Lê pares (u, yref) do arquivo de vetores."""
    vectors = []
    with open(filepath, "r") as f:
        for line in f:
            line = line.strip()
            if not line or line.startswith("#"):
                continue
            parts = line.split()
            vectors.append((int(parts[0]), int(parts[1])))
    return vectors


@cocotb.test()
async def test_ddsm1_reset(dut):
    """Verifica comportamento do reset síncrono."""
    clock = Clock(dut.clk, 10, unit="ns")
    cocotb.start_soon(clock.start())

    dut.rst_n.value = 0
    dut.en.value = 1
    dut.din.value = 0

    # Espera 3 ciclos com reset ativo
    for _ in range(3):
        await RisingEdge(dut.clk)

    # Verifica se saídas permanecem zeradas sob reset
    assert int(dut.dout.value) == 0, f"dout deve ser 0 sob reset, obtido {dut.dout.value}"
    assert int(dut.ovf.value) == 0, f"ovf deve ser 0 sob reset, obtido {dut.ovf.value}"

    # Libera reset
    await FallingEdge(dut.clk)
    dut.rst_n.value = 1
    await RisingEdge(dut.clk)


@cocotb.test()
async def test_ddsm1_vetores_senoide(dut):
    """Verifica bit a bit contra sim/vetores_ddsm1.txt (senoide nominal)."""
    clock = Clock(dut.clk, 10, unit="ns")
    cocotb.start_soon(clock.start())

    repo_root = Path(__file__).resolve().parent.parent
    vec_path = repo_root / "sim" / "vetores_ddsm1.txt"

    if not vec_path.exists():
        dut._log.warning(f"Arquivo {vec_path} nao encontrado, pulando teste de vetor.")
        return

    vectors = read_vectors(vec_path)
    dut._log.info(f"Testando {len(vectors)} amostras de {vec_path.name}...")

    # Reset síncrono
    dut.rst_n.value = 0
    dut.en.value = 1
    dut.din.value = 0
    for _ in range(3):
        await RisingEdge(dut.clk)
    await FallingEdge(dut.clk)
    dut.rst_n.value = 1

    divergencias = 0
    primeiro_erro = -1

    for i, (u, yref) in enumerate(vectors):
        dut.din.value = u
        await RisingEdge(dut.clk)
        await Timer(1, unit="ps")

        obtained = int(dut.dout.value)
        if obtained != yref:
            divergencias += 1
            if primeiro_erro < 0:
                primeiro_erro = i
            if divergencias <= 5:
                dut._log.error(f"Divergencia em i={i}: din={u}, esperado={yref}, obtido={obtained}")

    assert divergencias == 0, f"Falha: {divergencias} divergencias encontradas (primeira em i={primeiro_erro})"
    dut._log.info(f"Sucesso: {len(vectors)} amostras comparadas com 0 divergencias.")


@cocotb.test()
async def test_ddsm1_vetores_rampa(dut):
    """Verifica bit a bit contra sim/vetores_rampa.txt (rampa fundo de escala)."""
    clock = Clock(dut.clk, 10, unit="ns")
    cocotb.start_soon(clock.start())

    repo_root = Path(__file__).resolve().parent.parent
    vec_path = repo_root / "sim" / "vetores_rampa.txt"

    if not vec_path.exists():
        dut._log.warning(f"Arquivo {vec_path} nao encontrado, pulando teste de rampa.")
        return

    vectors = read_vectors(vec_path)
    dut._log.info(f"Testando {len(vectors)} amostras de rampa {vec_path.name}...")

    dut.rst_n.value = 0
    dut.en.value = 1
    dut.din.value = 0
    for _ in range(3):
        await RisingEdge(dut.clk)
    await FallingEdge(dut.clk)
    dut.rst_n.value = 1

    divergencias = 0
    for i, (u, yref) in enumerate(vectors):
        dut.din.value = u
        await RisingEdge(dut.clk)
        await Timer(1, unit="ps")

        obtained = int(dut.dout.value)
        if obtained != yref:
            divergencias += 1
            if divergencias <= 5:
                dut._log.error(f"Divergencia em rampa i={i}: din={u}, esperado={yref}, obtido={obtained}")

    assert divergencias == 0, f"Falha na rampa: {divergencias} divergencias encontradas"
    dut._log.info("Sucesso: Rampa validada bit a bit com 0 divergencias.")


@cocotb.test()
async def test_ddsm1_golden_model_python(dut):
    """Compara dinamicamente contra modelo de referencia implementado em Python."""
    clock = Clock(dut.clk, 10, unit="ns")
    cocotb.start_soon(clock.start())

    W_IN = 16
    GUARD = 2
    W_ACC = W_IN + GUARD
    FS = 1 << (W_IN - 1)
    ACC_MAX = (1 << (W_ACC - 1)) - 1
    ACC_MIN = -(1 << (W_ACC - 1))

    # Reset
    dut.rst_n.value = 0
    dut.en.value = 1
    dut.din.value = 0
    for _ in range(3):
        await RisingEdge(dut.clk)
    await FallingEdge(dut.clk)
    dut.rst_n.value = 1

    # Estado inicial do modelo Python
    acc = 0
    y_r = 0

    # Sequencia de teste com degraus e sinais alternados
    import random
    random.seed(42)
    test_inputs = (
        [0] * 50
        + [FS // 2] * 50
        + [-FS // 2] * 50
        + [FS - 1] * 50
        + [-FS] * 50
        + [random.randint(-FS, FS - 1) for _ in range(500)]
    )

    for i, u in enumerate(test_inputs):
        # Passo do modelo Python
        fb = FS if y_r else -FS
        acc_ext = acc + u - fb
        ovf_expected = 0
        if acc_ext > ACC_MAX:
            acc = ACC_MAX
            ovf_expected = 1
        elif acc_ext < ACC_MIN:
            acc = ACC_MIN
            ovf_expected = 1
        else:
            acc = acc_ext

        y_r = 1 if acc >= 0 else 0

        # Aplica no DUT
        dut.din.value = u
        await RisingEdge(dut.clk)
        await Timer(1, unit="ps")

        assert int(dut.dout.value) == y_r, f"Ciclo {i}: dout esperado={y_r}, obtido={int(dut.dout.value)}"
        assert int(dut.ovf.value) == ovf_expected, f"Ciclo {i}: ovf esperado={ovf_expected}, obtido={int(dut.ovf.value)}"

    dut._log.info(f"Sucesso: {len(test_inputs)} amostras validadas contra golden model Python em tempo real.")
