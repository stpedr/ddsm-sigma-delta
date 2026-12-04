#!/usr/bin/env python3
"""
vcd2saif.py — Conversor streaming VCD -> SAIF (IEEE 1801 / Synopsys) para OpenSTA.

Extrai atividade de chaveamento (T0, T1, TX, TC) apenas dentro da janela ativa
[t_start, t_end] (em unidades de timescale do VCD, ex: ps), descartando o
transitorio de reset e gerando um arquivo SAIF enxuto para `read_saif` no OpenSTA.
"""

import argparse
import re
import sys
from collections import defaultdict


def escape_saif_name(name: str) -> str:
    # Em SAIF, identificadores com barras invertidas ou colchetes sao escapados
    # Para sinais escalares normais (_001_, clk, etc.) permanece igual.
    # Para bits de vetor em SAIF: din[0] -> din\[0\]
    return name.replace("[", r"\[").replace("]", r"\]")


def parse_vcd_to_saif(vcd_path: str, saif_path: str, top_inst: str,
                      t_start_ns: float, t_end_ns: float | None):
    # Mapeamento id_code -> lista de (scope_tuple, net_name, width)
    id_to_nets: dict[str, list[tuple[tuple[str, ...], str, int]]] = defaultdict(list)
    timescale_ps = 1.0  # default 1ps
    scope_stack: list[str] = []

    with open(vcd_path, "r", encoding="utf-8", errors="replace") as f:
        # 1. Ler cabecalho ate $enddefinitions
        in_timescale = False
        for line in f:
            s = line.strip()
            if not s:
                continue
            if in_timescale:
                m = re.match(r"(\d+)\s*(fs|ps|ns|us|ms|s)", s)
                if m:
                    val = float(m.group(1))
                    unit = m.group(2)
                    mult = {"fs": 1e-3, "ps": 1.0, "ns": 1e3, "us": 1e6, "ms": 1e9, "s": 1e12}[unit]
                    timescale_ps = val * mult
                if "$end" in s:
                    in_timescale = False
                continue
            if s.startswith("$timescale"):
                m = re.search(r"(\d+)\s*(fs|ps|ns|us|ms|s)", s)
                if m:
                    val = float(m.group(1))
                    unit = m.group(2)
                    mult = {"fs": 1e-3, "ps": 1.0, "ns": 1e3, "us": 1e6, "ms": 1e9, "s": 1e12}[unit]
                    timescale_ps = val * mult
                if "$end" not in s:
                    in_timescale = True
                continue
            if s.startswith("$scope"):
                parts = s.split()
                if len(parts) >= 3:
                    scope_stack.append(parts[2])
            elif s.startswith("$upscope"):
                if scope_stack:
                    scope_stack.pop()
            elif s.startswith("$var"):
                # $var wire 1 ! clk $end
                # $var wire 16 " din [15:0] $end
                parts = s.split()
                if len(parts) >= 5:
                    width = int(parts[2])
                    code = parts[3]
                    ref = parts[4]
                    # Se houver slice separado (ex: din [15:0]), descartar o slice na chave
                    # Guardar apenas redes dentro de top_inst (ex: dut)
                    if top_inst in scope_stack:
                        idx = scope_stack.index(top_inst)
                        rel_scope = tuple(scope_stack[idx:])
                        # Apenas redes no nivel do top_inst (ignorar subcelulas UDP/primitives)
                        if len(rel_scope) == 1:
                            id_to_nets[code].append((rel_scope, ref, width))
            elif s.startswith("$enddefinitions"):
                break

        # Preparar acumuladores por id_code (apenas os monitorados no nivel dut)
        # Cada bit tem: val ('0','1','x'), t0, t1, tx, tc
        monitored_ids = set(id_to_nets.keys())
        id_widths = {code: id_to_nets[code][0][2] for code in monitored_ids}

        t_start = int(round(t_start_ns * 1000.0 / timescale_ps))
        t_end = int(round(t_end_ns * 1000.0 / timescale_ps)) if t_end_ns is not None else None

        # Estado atual por id_code:
        # Para width==1: char ('0','1','x','z')
        # Para width>1: string de comprimento width
        curr_val: dict[str, str] = {}
        last_t: dict[str, int] = {}
        # Estatisticas por (code, bit_idx): [t0, t1, tx, tc]
        stats: dict[str, list[list[int]]] = {}
        for code, w in id_widths.items():
            curr_val[code] = "x" * w
            last_t[code] = t_start
            stats[code] = [[0, 0, 0, 0] for _ in range(w)]

        curr_time = 0
        max_time = 0

        def accumulate(code: str, new_val: str, now: int):
            w = id_widths[code]
            old_val = curr_val[code]
            if now <= t_start:
                curr_val[code] = new_val
                last_t[code] = t_start
                return
            eff_now = now if (t_end is None or now <= t_end) else t_end
            prev_t = last_t[code]
            dt = eff_now - prev_t
            st = stats[code]
            if dt > 0:
                for b in range(w):
                    ov = old_val[b]
                    if ov == "0":
                        st[b][0] += dt
                    elif ov == "1":
                        st[b][1] += dt
                    else:
                        st[b][2] += dt
            if t_end is None or now <= t_end:
                for b in range(w):
                    ov = old_val[b]
                    nv = new_val[b]
                    if ov != nv and (ov in ("0", "1")) and (nv in ("0", "1")):
                        st[b][3] += 1
            curr_val[code] = new_val
            last_t[code] = eff_now

        # 2. Varrer eventos
        for line in f:
            if not line:
                continue
            c0 = line[0]
            if c0 == "#":
                curr_time = int(line[1:].strip())
                if curr_time > max_time:
                    max_time = curr_time
                if t_end is not None and curr_time > t_end:
                    break
            elif c0 in ("0", "1", "x", "X", "z", "Z"):
                code = line[1:].strip()
                if code in monitored_ids:
                    v = c0.lower()
                    if v != curr_val[code]:
                        accumulate(code, v, curr_time)
            elif c0 in ("b", "B"):
                parts = line[1:].split()
                if len(parts) == 2:
                    bits, code = parts[0].lower(), parts[1]
                    if code in monitored_ids:
                        w = id_widths[code]
                        # Extensao a esquerda padrao VCD
                        if len(bits) < w:
                            pad = bits[0] if bits[0] in ("x", "z") else "0"
                            bits = pad * (w - len(bits)) + bits
                        elif len(bits) > w:
                            bits = bits[-w:]
                        if bits != curr_val[code]:
                            accumulate(code, bits, curr_time)
            elif c0 == "$":
                continue

        final_t = t_end if t_end is not None else max_time
        duration = max(final_t - t_start, 1)

        # Fechar intervalo final [last_t, final_t] para todos os sinais
        for code, w in id_widths.items():
            dt = final_t - last_t[code]
            if dt > 0:
                ov = curr_val[code]
                st = stats[code]
                for b in range(w):
                    if ov[b] == "0":
                        st[b][0] += dt
                    elif ov[b] == "1":
                        st[b][1] += dt
                    else:
                        st[b][2] += dt

    # 3. Escrever arquivo SAIF
    # Em SAIF, bits de vetores MSB..LSB: se width==16, bits[0] eh bit 15, bits[15] eh bit 0
    # Nota: OpenSTA `read_saif -scope tb_power_gate/dut` espera INSTANCE tb_power_gate -> INSTANCE dut -> NET
    with open(saif_path, "w", encoding="utf-8") as out:
        out.write("(SAIFILE\n")
        out.write('(SAIFVERSION "2.0")\n')
        out.write('(DIRECTION "backward")\n')
        out.write('(DESIGN "ddsm")\n')
        out.write('(DATE "2026-12-03")\n')
        out.write('(VENDOR "Antigravity")\n')
        out.write('(PROGRAM_NAME "vcd2saif.py")\n')
        out.write('(VERSION "1.0")\n')
        out.write('(DIVIDER / )\n')
        out.write(f"(TIMESCALE {int(round(timescale_ps))} ps)\n")
        out.write(f"(DURATION {duration})\n")
        out.write("(INSTANCE tb_power_gate\n")
        out.write(f"  (INSTANCE {top_inst}\n")
        out.write("    (NET\n")
        seen_names = set()
        for code, nets in sorted(id_to_nets.items(), key=lambda kv: kv[1][0][1]):
            w = id_widths[code]
            st = stats[code]
            for (_, net_name, width) in nets:
                if width == 1:
                    sname = escape_saif_name(net_name)
                    if sname in seen_names:
                        continue
                    seen_names.add(sname)
                    t0, t1, tx, tc = st[0]
                    out.write(f"      ({sname} (T0 {t0}) (T1 {t1}) (TX {tx}) (TC {tc}) (IG 0))\n")
                else:
                    for b in range(width):
                        bit_idx = width - 1 - b
                        sname = escape_saif_name(f"{net_name}[{bit_idx}]")
                        if sname in seen_names:
                            continue
                        seen_names.add(sname)
                        t0, t1, tx, tc = st[b]
                        out.write(f"      ({sname} (T0 {t0}) (T1 {t1}) (TX {tx}) (TC {tc}) (IG 0))\n")
        out.write("    )\n")
        out.write("  )\n")
        out.write(")\n")
        out.write(")\n")

    print(f"SAIF gerado: {saif_path} | nets={len(seen_names)} | duration={duration} ({duration*timescale_ps/1e6:.2f} us)")


def main():
    p = argparse.ArgumentParser()
    p.add_argument("vcd", help="Arquivo VCD de entrada")
    p.add_argument("saif", help="Arquivo SAIF de saida")
    p.add_argument("--top", default="dut", help="Nome da instancia do DUT no VCD")
    p.add_argument("--t-start-ns", type=float, default=35.0, help="Inicio da janela ativa (ns)")
    p.add_argument("--t-end-ns", type=float, default=None, help="Fim da janela ativa (ns)")
    args = p.parse_args()
    parse_vcd_to_saif(args.vcd, args.saif, args.top, args.t_start_ns, args.t_end_ns)


if __name__ == "__main__":
    main()
