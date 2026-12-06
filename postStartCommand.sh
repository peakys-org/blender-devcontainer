#!/usr/bin/env bash
python -m pip install --break-system-packages ruamel.yaml
python blender_services.py
cp blender_services.json .devcontainer/
