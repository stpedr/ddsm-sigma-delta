"""
test_ddsm_mash111.py — Testbench cocotb para o modulador MASH 1-1-1 de 3a ordem.

Executa:
1. Teste de reset síncrono.
2. Comparação ciclo a ciclo com os vetores de referência do golden model
   (sim/vetores_mash111.txt e sim/vetores_mash111_rampa.txt).
3. Verificação com modelo dourado MASH 1-1-1 embutido em Python.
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
async def test_ddsm_mash111_reset(dut):
    """Verifica comportamento do reset síncrono."""
    clock = Clock(dut.clk, 10, unit="ns")
    cocotb.start_soon(clock.start())

    dut.rst_n.value = 0
    dut.en.value = 1
    dut.din.value = 0

    for _ in range(3):
        await RisingEdge(dut.clk)

    assert int(dut.dout1.value) == 0, f"dout1 deve ser 0 sob reset, obtido {dut.dout1.value}"
    assert int(dut.dout2.value) == 0, f"dout2 deve ser 0 sob reset, obtido {dut.dout2.value}"
    assert int(dut.dout3.value) == 0, f"dout3 deve ser 0 sob reset, obtido {dut.dout3.value}"
    assert int(dut.ovf.value) == 0, f"ovf deve ser 0 sob reset, obtido {dut.ovf.value}"
    assert dut.dout_mash.value.to_signed() == -1, f"dout_mash deve ser -1 sob reset, obtido {dut.dout_mash.value.to_signed()}"

    await FallingEdge(dut.clk)
    dut.rst_n.value = 1
    await RisingEdge(dut.clk)


@cocotb.test()
async def test_ddsm_mash111_vetores_senoide(dut):
    """Verifica bit a bit contra sim/vetores_mash111.txt (senoide nominal A=0.50)."""
    clock = Clock(dut.clk, 10, unit="ns")
    cocotb.start_soon(clock.start())

    repo_root = Path(__file__).resolve().parent.parent
    vec_path = repo_root / "sim" / "vetores_mash111.txt"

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

        obtained = dut.dout_mash.value.to_signed()
        if obtained != yref:
            divergencias += 1
            if primeiro_erro < 0:
                primeiro_erro = i
            if divergencias <= 5:
                dut._log.error(f"Divergencia em i={i}: din={u}, esperado={yref}, obtido={obtained}")

    assert divergencias == 0, f"Falha: {divergencias} divergencias (primeira em i={primeiro_erro})"
    dut._log.info(f"Sucesso: {len(vectors)} amostras validadas com 0 divergencias.")


@cocotb.test()
async def test_ddsm_mash111_vetores_rampa(dut):
    """Verifica bit a bit contra sim/vetores_mash111_rampa.txt (rampa na faixa)."""
    clock = Clock(dut.clk, 10, unit="ns")
    cocotb.start_soon(clock.start())

    repo_root = Path(__file__).resolve().parent.parent
    vec_path = repo_root / "sim" / "vetores_mash111_rampa.txt"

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

        obtained = dut.dout_mash.value.to_signed()
        if obtained != yref:
            divergencias += 1
            if primeiro_erro < 0:
                primeiro_erro = i
            if divergencias <= 5:
                dut._log.error(f"Divergencia em i={i}: din={u}, esperado={yref}, obtido={obtained}")

    assert divergencias == 0, f"Falha: {divergencias} divergencias (primeira em i={primeiro_erro})"
    dut._log.info(f"Sucesso: Rampa MASH 1-1-1 validada com 0 divergencias.")


@cocotb.test()
async def test_ddsm_mash111_golden_model_python(dut):
    """Verifica dinamicamente contra o modelo MASH 1-1-1 implementado em Python."""
    clock = Clock(dut.clk, 10, unit="ns")
    cocotb.start_soon(clock.start())

    W_IN = 16
    GUARD = 2
    W_ACC = W_IN + GUARD
    FS = 1 << (W_IN - 1)
    ACC_MAX = (1 << (W_ACC - 1)) - 1
    ACC_MIN = -(1 << (W_ACC - 1))

    dut.rst_n.value = 0
    dut.en.value = 1
    dut.din.value = 0
    for _ in range(3):
        await RisingEdge(dut.clk)
    await FallingEdge(dut.clk)
    dut.rst_n.value = 1

    acc1 = 0
    acc2 = 0
    acc3 = 0
    y1_r = 0
    y2_r = 0
    y3_r = 0

    s1_d1, s1_d2 = -1, -1
    s2_d1, s2_d2 = -1, -1
    s3_d1, s3_d2 = -1, -1

    random.seed(42)
    test_inputs = (
        [0] * 50
        + [FS // 2] * 50
        + [-FS // 2] * 50
        + [29491] * 50
        + [-29491] * 50
        + [FS - 1] * 100
        + [-FS] * 100
        + [0] * 50
        + [random.randint(-FS, FS - 1) for _ in range(500)]
    )

    for i, din_val in enumerate(test_inputs):
        fb1 = FS if y1_r else -FS
        fb2 = FS if y2_r else -FS
        fb3 = FS if y3_r else -FS

        u2 = acc1 - fb1
        u3 = acc2 - fb2

        acc1_ext = acc1 + din_val - fb1
        acc2_ext = acc2 + u2 - fb2
        acc3_ext = acc3 + u3 - fb3

        sat1 = (acc1_ext > ACC_MAX) or (acc1_ext < ACC_MIN)
        sat2 = (acc2_ext > ACC_MAX) or (acc2_ext < ACC_MIN)
        sat3 = (acc3_ext > ACC_MAX) or (acc3_ext < ACC_MIN)
        ovf_expected = 1 if (sat1 or sat2 or sat3) else 0

        acc1_nxt = min(max(acc1_ext, ACC_MIN), ACC_MAX)
        acc2_nxt = min(max(acc2_ext, ACC_MIN), ACC_MAX)
        acc3_nxt = min(max(acc3_ext, ACC_MIN), ACC_MAX)

        acc1 = acc1_nxt
        acc2 = acc2_nxt
        acc3 = acc3_nxt

        y1_nxt = 1 if acc1 >= 0 else 0
        y2_nxt = 1 if acc2 >= 0 else 0
        y3_nxt = 1 if acc3 >= 0 else 0

        s1_d2 = s1_d1
        s1_d1 = 1 if y1_r else -1

        s2_d2 = s2_d1
        s2_d1 = 1 if y2_r else -1

        s3_d2 = s3_d1
        s3_d1 = 1 if y3_r else -1

        s3_cur = 1 if y3_nxt else -1
        expected_dcl = s1_d2 + (s2_d1 - s2_d2) + (s3_cur - 2 * s3_d1 + s3_d2)

        y1_r = y1_nxt
        y2_r = y2_nxt
        y3_r = y3_nxt

        dut.din.value = din_val
        await RisingEdge(dut.clk)
        await Timer(1, unit="ps")

        obtained_dcl = dut.dout_mash.value.to_signed()
        assert obtained_dcl == expected_dcl, f"Ciclo {i} (din={din_val}): esperado={expected_dcl}, obtido={obtained_dcl}"
        assert int(dut.ovf.value) == ovf_expected, f"Ciclo {i} (din={din_val}): ovf esperado={ovf_expected}, obtido={int(dut.ovf.value)}"

    dut._log.info(f"Sucesso: {len(test_inputs)} amostras validadas contra golden model Python.")
