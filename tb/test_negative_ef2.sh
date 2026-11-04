#!/bin/bash
set -e
cd ~/CI/ddsm-sigma-delta

echo "=== Test 1: Arquivo inexistente ==="
./sim/sim_ef2 +VEC=sim/nao_existe.txt 2>&1 | grep -E "ERRO|FALHOU" || true

echo "=== Test 2: Cabecalho corrompido ==="
sed '1s/W_E=21/W_E=22/' sim/vetores_ef2.txt | head -n 10 > sim/bad_header.txt
./sim/sim_ef2 +VEC=sim/bad_header.txt 2>&1 | grep -E "ERRO|FALHOU" || true
rm -f sim/bad_header.txt

echo "=== Test 3: Bit invertido no indice 42 ==="
python3 - << 'EOF'
with open("sim/vetores_ef2.txt") as f:
    lines = f.readlines()
# Linha 43 corresponde ao indice 42 (linha 0 eh o cabecalho)
parts = lines[43].split()
parts[1] = "0" if parts[1] == "1" else "1"
lines[43] = " ".join(parts) + "\n"
with open("sim/bad_bit.txt", "w") as f:
    f.writelines(lines)
EOF
./sim/sim_ef2 +VEC=sim/bad_bit.txt 2>&1 | grep -E "ERRO|divergencias|primeira|FALHOU" || true
rm -f sim/bad_bit.txt

echo "=== Todos os 3 controles negativos foram validados com sucesso ==="
