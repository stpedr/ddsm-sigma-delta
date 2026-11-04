"""
test_ddsm_ef2.py — Testbench cocotb para o modulador DDSM de 2a ordem Error-Feedback (EF2).

Executa:
1. Teste de reset síncrono.
2. Comparação ciclo a ciclo com os vetores de referência do golden model
   (sim/vetores_ef2.txt e sim/vetores_ef2_rampa.txt).
3. Verificação de saturação nos extremos e recuperação imediata.
4. Verificação dinâmica com modelo Error-Feedback embutido em Python.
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
async def test_ddsm_ef2_reset(dut):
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
async def test_ddsm_ef2_vetores_senoide(dut):
    """Verifica bit a bit contra sim/vetores_ef2.txt (senoide nominal A=0.50)."""
    clock = Clock(dut.clk, 10, unit="ns")
    cocotb.start_soon(clock.start())

    repo_root = Path(__file__).resolve().parent.parent
    vec_path = repo_root / "sim" / "vetores_ef2.txt"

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
async def test_ddsm_ef2_vetores_rampa(dut):
    """Verifica bit a bit contra sim/vetores_ef2_rampa.txt (rampa na faixa)."""
    clock = Clock(dut.clk, 10, unit="ns")
    cocotb.start_soon(clock.start())

    repo_root = Path(__file__).resolve().parent.parent
    vec_path = repo_root / "sim" / "vetores_ef2_rampa.txt"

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

    assert divergencias == 0, f"Falha na rampa EF2: {divergencias} divergencias"
    dut._log.info("Sucesso: Rampa EF2 validada com 0 divergencias.")


@cocotb.test()
async def test_ddsm_ef2_golden_model_python(dut):
    """Verifica dinamicamente contra o modelo Error-Feedback implementado em Python."""
    clock = Clock(dut.clk, 10, unit="ns")
    cocotb.start_soon(clock.start())

    W_IN = 16
    W_E = 21
    FS = 1 << (W_IN - 1)
    E_MAX = (1 << (W_E - 1)) - 1
    E_MIN = -(1 << (W_E - 1))

    dut.rst_n.value = 0
    dut.en.value = 1
    dut.din.value = 0
    for _ in range(3):
        await RisingEdge(dut.clk)
    await FallingEdge(dut.clk)
    dut.rst_n.value = 1

    e_d1 = 0
    e_d2 = 0

    random.seed(42)
    # Sequencia de teste contendo regime moderado, borda de faixa e sobrecarga
    test_inputs = (
        [0] * 50
        + [FS // 2] * 50
        + [-FS // 2] * 50
        + [29491] * 50       # borda especificada +0.9
        + [-29491] * 50      # borda especificada -0.9
        + [FS - 1] * 100     # sobrecarga +FS (saturacao ativa)
        + [-FS] * 100        # sobrecarga -FS (saturacao ativa)
        + [0] * 50           # recuperacao rapida
        + [random.randint(-29491, 29491) for _ in range(500)]
    )

    for i, u in enumerate(test_inputs):
        # Filtro de erro: He(z) = 2*z^-1 - z^-2
        v = u - 2 * e_d1 + e_d2
        y_comb = 1 if v >= 0 else 0
        yfb = FS if y_comb else -FS
        e_full = yfb - v

        sat_active = (e_full > E_MAX) or (e_full < E_MIN)
        ovf_expected = 1 if sat_active else 0

        e_sat = max(min(e_full, E_MAX), E_MIN)

        dut.din.value = u
        await RisingEdge(dut.clk)
        await Timer(1, unit="ps")

        assert int(dut.dout.value) == y_comb, f"Ciclo {i} (din={u}): dout esperado={y_comb}, obtido={int(dut.dout.value)}"
        assert int(dut.ovf.value) == ovf_expected, f"Ciclo {i} (din={u}): ovf esperado={ovf_expected}, obtido={int(dut.ovf.value)}"

        # Atualiza registradores para o proximo ciclo
        e_d2 = e_d1
        e_d1 = e_sat

    dut._log.info(f"Sucesso: {len(test_inputs)} amostras validadas contra golden model Python (com saturacao e recuperacao).")
