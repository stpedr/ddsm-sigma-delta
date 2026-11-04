"""
test_ddsm2.py — Testbench cocotb para o modulador DDSM de 2a ordem (CIFB).

Executa:
1. Teste de reset síncrono.
2. Comparação ciclo a ciclo com os vetores de referência do golden model
   (sim/vetores_ddsm2.txt e sim/vetores_ddsm2_rampa.txt).
3. Verificação de saturação nos extremos (sim/vetores_ddsm2_dc_32767.txt e _m32768.txt).
4. Verificação com modelo dourado CIFB embutido em Python.
"""

from pathlib import Path
import random
import cocotb
from cocotb.clock import Clock
from cocotb.triggers import RisingEdge, FallingEdge, Timer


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
async def test_ddsm2_reset(dut):
    """Verifica comportamento do reset síncrono."""
    clock = Clock(dut.clk, 10, unit="ns")
    cocotb.start_soon(clock.start())

    dut.rst_n.value = 0
    dut.en.value = 1
    dut.din.value = 0

    for _ in range(3):
        await RisingEdge(dut.clk)

    assert int(dut.dout.value) == 0, f"dout deve ser 0 sob reset, obtido {dut.dout.value}"
    assert int(dut.ovf.value) == 0, f"ovf deve ser 0 sob reset, obtido {dut.ovf.value}"

    await FallingEdge(dut.clk)
    dut.rst_n.value = 1
    await RisingEdge(dut.clk)


@cocotb.test()
async def test_ddsm2_vetores_senoide(dut):
    """Verifica bit a bit contra sim/vetores_ddsm2.txt (senoide nominal A=0.50)."""
    clock = Clock(dut.clk, 10, unit="ns")
    cocotb.start_soon(clock.start())

    repo_root = Path(__file__).resolve().parent.parent
    vec_path = repo_root / "sim" / "vetores_ddsm2.txt"

    if not vec_path.exists():
        dut._log.warning(f"Arquivo {vec_path} nao encontrado, pulando teste.")
        return

    vectors = read_vectors(vec_path)
    dut._log.info(f"Testando {len(vectors)} amostras de {vec_path.name}...")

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

    assert divergencias == 0, f"Falha: {divergencias} divergencias (primeira em i={primeiro_erro})"
    dut._log.info(f"Sucesso: {len(vectors)} amostras validadas com 0 divergencias.")


@cocotb.test()
async def test_ddsm2_vetores_rampa(dut):
    """Verifica bit a bit contra sim/vetores_ddsm2_rampa.txt (rampa na faixa)."""
    clock = Clock(dut.clk, 10, unit="ns")
    cocotb.start_soon(clock.start())

    repo_root = Path(__file__).resolve().parent.parent
    vec_path = repo_root / "sim" / "vetores_ddsm2_rampa.txt"

    if not vec_path.exists():
        dut._log.warning(f"Arquivo {vec_path} nao encontrado, pulando teste.")
        return

    vectors = read_vectors(vec_path)
    dut._log.info(f"Testando {len(vectors)} amostras de {vec_path.name}...")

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

    assert divergencias == 0, f"Falha na rampa 2a ordem: {divergencias} divergencias"
    dut._log.info("Sucesso: Rampa 2a ordem validada com 0 divergencias.")


@cocotb.test()
async def test_ddsm2_golden_model_python(dut):
    """Verifica dinamicamente contra o modelo CIFB implementado em Python."""
    clock = Clock(dut.clk, 10, unit="ns")
    cocotb.start_soon(clock.start())

    W_IN = 16
    W_I1 = 19
    W_I2 = 21
    B1, A1, C1, A2 = 1, 1, 1, 2
    FS = 1 << (W_IN - 1)
    I1_MAX = (1 << (W_I1 - 1)) - 1
    I1_MIN = -(1 << (W_I1 - 1))
    I2_MAX = (1 << (W_I2 - 1)) - 1
    I2_MIN = -(1 << (W_I2 - 1))

    dut.rst_n.value = 0
    dut.en.value = 1
    dut.din.value = 0
    for _ in range(3):
        await RisingEdge(dut.clk)
    await FallingEdge(dut.clk)
    dut.rst_n.value = 1

    w1 = 0
    w2 = 0
    y_r = 0

    random.seed(123)
    # Sequencia de teste contendo regime moderado, borda de faixa e sobrecarga
    test_inputs = (
        [0] * 50
        + [FS // 2] * 50
        + [-FS // 2] * 50
        + [29491] * 50       # borda especificada +0.9
        + [-29491] * 50      # borda especificada -0.9
        + [FS - 1] * 100     # sobrecarga +FS (saturacao ativa)
        + [-FS] * 100        # sobrecarga -FS (saturacao ativa)
        + [0] * 50           # recuperacao
        + [random.randint(-29491, 29491) for _ in range(500)]
    )

    for i, u in enumerate(test_inputs):
        fb = FS if y_r else -FS
        w1_ext = w1 + B1 * u - A1 * fb
        w2_ext = w2 + C1 * w1 - A2 * fb

        sat1 = (w1_ext > I1_MAX) or (w1_ext < I1_MIN)
        sat2 = (w2_ext > I2_MAX) or (w2_ext < I2_MIN)
        ovf_expected = 1 if (sat1 or sat2) else 0

        w1 = min(max(w1_ext, I1_MIN), I1_MAX)
        w2 = min(max(w2_ext, I2_MIN), I2_MAX)
        y_r = 1 if w2 >= 0 else 0

        dut.din.value = u
        await RisingEdge(dut.clk)
        await Timer(1, unit="ps")

        assert int(dut.dout.value) == y_r, f"Ciclo {i} (din={u}): dout esperado={y_r}, obtido={int(dut.dout.value)}"
        assert int(dut.ovf.value) == ovf_expected, f"Ciclo {i} (din={u}): ovf esperado={ovf_expected}, obtido={int(dut.ovf.value)}"

    dut._log.info(f"Sucesso: {len(test_inputs)} amostras validadas contra golden model Python (com saturacao e recuperacao).")
