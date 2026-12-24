# python -m pip install --break-system-packages ruamel.yaml
# python blender_services.py
# cp blender_services.json .devcontainer/
import copy
import json
from ruamel.yaml import YAML
yaml = YAML()
yaml.preserve_quotes = True
yaml.indent(mapping=2, sequence=4, offset=2)

with open('./blender_services.json', 'r') as f:
    services = json.load(f)
# 全サービスが devcontainer のネットワーク名前空間を共有する (network_mode: service:devcontainer) ため、
# websockify の公開ポート (port) と wayvnc の内部ポート (port + INTERNAL_PORT_OFFSET) はすべて重複してはならない。
INTERNAL_PORT_OFFSET = 1000
RESERVED_PORTS = {3000}  # novnc
ports = [services[service]['port'] for service in services]
internal_ports = [port + INTERNAL_PORT_OFFSET for port in ports]
all_ports = ports + internal_ports
if len(all_ports) != len(set(all_ports)) or RESERVED_PORTS & set(all_ports):
    raise ValueError(f'Duplicate ports found in blender_services.json (port, port+{INTERNAL_PORT_OFFSET} and {sorted(RESERVED_PORTS)} must all be unique)')

with open('./.devcontainer/compose.yaml', 'r') as f:
    compose = yaml.load(f)

compose['x-volumes'] = ['../:/workspaces/development/',]
compose['volumes'] = {}
[compose['services'].pop(service) for service in list(compose['services'].keys()) if (service not in ['devcontainer', 'novnc'])]

for service in services:
    version = services[service]['version']
    port = services[service]['port']
    resources = services[service].get('resources', None)
    compose['services'][service] = copy.deepcopy(compose['x-blender'])
    compose['services'][service]['build']['args'][0] = f'BLENDER_VERSION={version}'
    compose['services'][service]['image'] = f'ghcr.io/peakys-org/blender-devcontainer/blender:{version}'
    compose['services'][service]['environment'][0] = f'WAYVNC_PORT={port}'
    compose['services'][service]['environment'][1] = f'SERVICE_NAME={service}'
    compose['services'][service]['environment'][3] = f'WAYVNC_INTERNAL_PORT={port + INTERNAL_PORT_OFFSET}'
    compose['services'][service]['volumes'][0] = f'../:/workspaces/development/'
    compose['services'][service]['volumes'][1] = f'{service}:/workspaces/blender/'
    if resources:
        compose['services'][service]['volumes'][2] = f'{resources}:/workspaces/blender/portable/'
    else:
        compose['services'][service]['volumes'].pop()
    compose['volumes'][service] = None
    compose['x-volumes'].append(f'{service}:/workspaces/{service}/')
compose['services']['devcontainer']['volumes'] = compose['x-volumes']

with open('./.devcontainer/compose.yaml', 'w') as f:
    yaml.dump(compose, f)


with open('./.devcontainer/devcontainer.json', 'r') as f:
    devcontainer = json.load(f)

forward_ports = devcontainer.setdefault('forwardPorts', [])
forward_ports += [services[service]['port'] for service in services]
forward_ports = list(set(forward_ports))

ports_attributes = devcontainer.setdefault('portsAttributes', {})
ports_attributes.update({str(services[service]['port']): {'label': service} for service in services})

with open('./.devcontainer/devcontainer.json', 'w') as f:
    json.dump(devcontainer, f, indent=2)
    f.write('\n')
