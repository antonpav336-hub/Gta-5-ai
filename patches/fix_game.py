from pathlib import Path

def replace(path, old, new):
    p = Path(path)
    s = p.read_text()
    if old not in s:
        raise SystemExit(f"Patch target not found in {path}")
    p.write_text(s.replace(old, new, 1))

replace('app/car-evolve/src/game/GameEngine.ts',
    'this.camera.position.set(8, 6, 10); this.camera.lookAt(0, 1, 0);',
    'this.camera.position.set(0, 5.2, 11.5); this.camera.lookAt(0, 1, -3);')
replace('app/car-evolve/src/game/GameEngine.ts',
    'this.camera.position.lerp(new THREE.Vector3(this.state.x + 5.5, this.state.y + 4.2, this.state.z + 9), .075);',
    'this.camera.position.lerp(new THREE.Vector3(this.state.x * .72, this.state.y + 1.05, this.state.z + 10.5), .11);')
replace('app/car-evolve/src/game/GameEngine.ts',
    'this.camera.lookAt(this.state.x, this.state.y + .8, this.state.z - 4);',
    'this.camera.lookAt(this.state.x, this.state.y + .65, this.state.z - 5.5);')
replace('app/car-evolve/src/game/GameEngine.ts',
    'this.camera.position.set(Math.sin(t) * 8, 5.2, 8 + Math.cos(t) * 1.5); this.camera.lookAt(0, 1, 0);',
    'this.camera.position.set(Math.sin(t) * 2.2, 4.8, 10.5 + Math.cos(t) * .8); this.camera.lookAt(0, 1, -2.5);')
replace('app/car-evolve/src/game/GameEngine.ts',
    'this.car.group.rotation.z = THREE.MathUtils.lerp(this.car.group.rotation.z, -this.steering * .12, .12);',
    'this.car.group.rotation.z = THREE.MathUtils.lerp(this.car.group.rotation.z, -this.steering * .08, .12);\n      this.car.group.rotation.y = THREE.MathUtils.lerp(this.car.group.rotation.y, this.steering * .055, .1);')
p = Path('app/car-evolve/src/game/carFactory.ts'); s = p.read_text()
old = """  const glass = new THREE.MeshStandardMaterial({ color: 0x142638, metalness: .3, roughness: .16 });
  box(group, [1.72, .55, .06], [0, 1.42, .96], 0x142638, glass);
  box(group, [1.72, .52, .06], [0, 1.42, -1.2], 0x142638, glass);"""
new = """  const glass = new THREE.MeshStandardMaterial({ color: 0x142638, metalness: .3, roughness: .16 });
  box(group, [1.72, .55, .06], [0, 1.42, -1.2], 0x142638, glass);
  box(group, [1.72, .52, .06], [0, 1.42, .96], 0x142638, glass);"""
if old not in s: raise SystemExit('Windshield patch target not found')
s = s.replace(old, new, 1)
old = """  box(group, [2.2, .24, .2], [0, .58, 2.2], 0x20252a);
  box(group, [2.2, .24, .2], [0, .58, -2.2], 0x20252a);
  box(group, [1.75, .28, .1], [0, .9, 2.25], 0x252b31);
  for (const x of [-.82, .82]) {
    box(group, [.42, .19, .08], [x, .98, 2.31], 0xfff2c0);
    box(group, [.42, .16, .08], [x, .95, -2.31], 0xe73528);
  }"""
new = """  box(group, [2.2, .24, .2], [0, .58, -2.2], 0x20252a);
  box(group, [2.2, .24, .2], [0, .58, 2.2], 0x20252a);
  box(group, [1.75, .28, .1], [0, .9, -2.25], 0x252b31);
  for (const x of [-.82, .82]) {
    box(group, [.42, .19, .08], [x, .98, -2.31], 0xfff2c0);
    box(group, [.42, .16, .08], [x, .95, 2.31], 0xe73528);
  }"""
if old not in s: raise SystemExit('Front/rear lights patch target not found')
s = s.replace(old, new, 1)
p.write_text(s)
p = Path('app/car-evolve/src/game/physics.ts'); s = p.read_text()
s = s.replace('steering * (s.onGround ? 15 : 5)', 'steering * (s.onGround ? 11 : 4.2)')
s = s.replace('Math.pow(.08, dt)', 'Math.pow(s.onGround ? .16 : .72, dt)')
s = s.replace('rocket ? 28 : 3.5', 'rocket ? 25 : 2.4')
s = s.replace('s.vy -= 19.5 * dt', 's.vy -= 16.5 * dt')
p.write_text(s)
p = Path('app/car-evolve/src/game/terrain.ts'); s = p.read_text()
old = """  const road = new THREE.Mesh(new THREE.PlaneGeometry(12, 2400, 1, 120), roadMat);
  road.rotation.x = -Math.PI / 2; road.position.set(0, -.12, -1160); road.receiveShadow = true; scene.add(road);"""
new = """  const roadGeometry = new THREE.PlaneGeometry(12, 2400, 24, 480);
  const positions = roadGeometry.attributes.position as THREE.BufferAttribute;
  for (let i = 0; i < positions.count; i++) {
    const worldZ = -1160 - positions.getY(i);
    positions.setZ(i, getRoadHeight(worldZ) + .035);
  }
  positions.needsUpdate = true; roadGeometry.computeVertexNormals();
  const road = new THREE.Mesh(roadGeometry, roadMat);
  road.rotation.x = -Math.PI / 2; road.position.set(0, 0, -1160); road.receiveShadow = true; scene.add(road);"""
if old not in s: raise SystemExit('Road mesh patch target not found')
s = s.replace(old, new, 1)
old = """  const ramp = new THREE.Mesh(new THREE.BoxGeometry(12, .6, 17), new THREE.MeshStandardMaterial({ color: 0x6f777e }));
  ramp.position.set(0, 1.1, -158); ramp.rotation.x = -.22; scene.add(ramp);"""
new = """  const edgeMat = new THREE.MeshStandardMaterial({ color: 0xf2a93b, roughness: .7 });
  for (const x of [-5.8, 5.8]) {
    const rail = new THREE.Mesh(new THREE.BoxGeometry(.18, .16, 2400), edgeMat);
    rail.position.set(x, .18, -1160); rail.receiveShadow = true; scene.add(rail);
  }"""
if old not in s: raise SystemExit('Ramp patch target not found')
p.write_text(s.replace(old, new, 1))
