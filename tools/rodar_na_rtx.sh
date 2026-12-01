#!/usr/bin/env bash
# Sobe o jogo na RTX 3060 em vez da iGPU AMD.
#
# MEDIDO em 2026-08-28: esta máquina tem as duas placas
#   01:00.0 NVIDIA GA104 [GeForce RTX 3060]
#   06:00.0 AMD Cezanne [Radeon Vega]
# e o Godot escolhe a AMD por padrão. Com a NVIDIA, o tempo de GPU por quadro
# cai de 7,5 ms para 1,79 ms.
#
# Confira a primeira linha do log: tem de dizer `Using Device: NVIDIA`.
exec env DISPLAY="${DISPLAY:-:1}" \
  __NV_PRIME_RENDER_OFFLOAD=1 \
  __GLX_VENDOR_LIBRARY_NAME=nvidia \
  /home/julianshin/Apps/Godot_v4.7-stable_linux.x86_64 \
  --rendering-driver opengl3 "$@"
