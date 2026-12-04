#!/usr/bin/env python3
"""Sanity check file presence, module names and QSF locations (NOT HDL compile)."""
from pathlib import Path
import re
base=Path(__file__).resolve().parents[1]
modules={}
for path in (base/'rtl').glob('*.v'):
    src=re.sub(r'//[^\n]*','',path.read_text())
    names=re.findall(r'\bmodule\s+(\w+)',src)
    if len(names)!=1 or src.count('endmodule')!=1:
        raise SystemExit(f'FAIL module structure {path.name}: {names}')
    name=names[0]
    if name in modules: raise SystemExit(f'FAIL duplicated module {name}')
    modules[name]=path
required={'game_fsm','scoreboard','goal_effect','button_debounce','vga_timing',
'vga_renderer','vga_text','adc_capture','joystick_paddle',
'opponent_fsm','puck_physics','air_hockey_core','de10_lite_top','hex7seg'}
if not required <= modules.keys(): raise SystemExit('Missing RTL modules: '+str(required-modules.keys()))
qsf=(base/'quartus/air_hockey.qsf').read_text()
for name in modules:
    if f'../rtl/{name}.v' not in qsf: raise SystemExit('Not in QSF: '+name)
locs=re.findall(r'set_location_assignment\s+PIN_(\w+)\s+-to\s+(\S+)',qsf)
assert len(locs)==len({x[1] for x in locs}), 'Repeated constrained signal'
assert len(locs)==len({x[0] for x in locs}), 'Repeated physical pin'
assert len(locs)>=80, 'Expected most board pins'
for f in ['tb_game_fsm','tb_adc_joystick','tb_opponent_physics','tb_vga','tb_core_integration']:
    assert (base/f'tb/{f}.v').exists(),f
print(f'PASS structural sanity checks: {len(modules)} modules, {len(locs)} distinct constrained pins, 5 testbenches')
print('NOTE: This is NOT Verilog syntax checking, simulation, synthesis, or hardware validation.')
