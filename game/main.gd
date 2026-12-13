extends Node3D

const WALK_SPEED := 5.2
const RUN_SPEED := 8.0
const GRAVITY := 18.0
const JUMP_VELOCITY := 6.0

var player: CharacterBody3D
var camera: Camera3D
var camera_yaw := 0.0
var camera_distance := 5.8
var status_label: Label
var money := 2500
var current_job := ""
var job_payout := 350
var job_target := Vector3.ZERO
var job_destination_marker: MeshInstance3D
var job_active := false
var controls := {"forward": false, "back": false, "left": false, "right": false, "run": false}
var touch_root: Control
var player_body_mesh: Node3D
var player_collider: CollisionShape3D
var active_vehicle: CharacterBody3D
var vehicles: Array[CharacterBody3D] = []
var npc_nodes: Array[CharacterBody3D] = []
var wanted_level := 0
var wanted_label: Label
var health_label: Label
var police_unit: CharacterBody3D
var player_health := 100
var police_hit_cooldown := 0.0
var vehicle_speed := 0.0
var npc_attack_cooldown := 0.0

func _ready() -> void:
    _build_world()
    _spawn_vehicles()
    _spawn_civilians()
    _build_player(Vector3(0, 1, 12))
    _build_hud()
    _set_status("Bem-vindo a NYX CITY. Explore a cidade e encontre um emprego.")

func _build_world() -> void:
    var world_env := WorldEnvironment.new()
    var env := Environment.new()
    env.background_mode = Environment.BG_COLOR
    env.background_color = Color("#101827")
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color("#b8a5ff")
    env.ambient_light_energy = 0.65
    world_env.environment = env
    add_child(world_env)

    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-48, -28, 0)
    sun.light_energy = 1.1
    add_child(sun)

    _solid_box("Asphalt", Vector3(0, -0.6, 0), Vector3(180, 1, 180), Color("#252b36"))
    _solid_box("Central Avenue", Vector3(0, -0.02, 0), Vector3(18, 0.08, 150), Color("#171c26"))
    _solid_box("Cross Street", Vector3(0, 0.0, 0), Vector3(150, 0.08, 18), Color("#171c26"))
    for x in [-8.0, 8.0]:
        _solid_box("Sidewalk", Vector3(x, 0.12, 0), Vector3(2, 0.25, 150), Color("#737987"))
    for z in [-8.0, 8.0]:
        _solid_box("Sidewalk", Vector3(0, 0.12, z), Vector3(150, 0.25, 2), Color("#737987"))

    var palette := [Color("#39445c"), Color("#4b3d69"), Color("#34566a"), Color("#5a4656"), Color("#45515a")]
    var index := 0
    for x in [-48.0, -32.0, -20.0, 20.0, 32.0, 48.0]:
        for z in [-48.0, -30.0, 30.0, 48.0]:
            var height := 7.0 + float((index * 7) % 18)
            _solid_box("City Building %02d" % index, Vector3(x, height / 2.0, z), Vector3(10, height, 10), palette[index % palette.size()])
            _label_3d("NYX", Vector3(x, height + 1.0, z))
            index += 1

    _make_landmark("NYX CENTRAL", Vector3(0, 0, -56), Vector3(18, 12, 12), Color("#6d42bd"))
    _make_landmark("HOSPITAL", Vector3(-36, 0, 20), Vector3(14, 8, 12), Color("#dce5ef"))
    _make_landmark("DELEGACIA", Vector3(36, 0, 20), Vector3(14, 8, 12), Color("#244c83"))
    _make_landmark("NYX GARAGE", Vector3(36, 0, -36), Vector3(14, 7, 12), Color("#b45a32"))
    _make_job_marker(Vector3(0, 0, 25))
    _make_job_marker(Vector3(-48, 0, -18))
    _make_job_marker(Vector3(48, 0, 48))

func _build_player(spawn: Vector3) -> void:
    player = CharacterBody3D.new()
    player.name = "Player"
    player.position = spawn
    add_child(player)
    player_body_mesh = _create_human_character("NYX_Player", Color("#263c72"), Color("#252a36"), Color("#171923"), Color("#4b3026"))
    player.add_child(player_body_mesh)
    var collider := CollisionShape3D.new()
    var capsule := CapsuleShape3D.new()
    capsule.radius = 0.34
    capsule.height = 1.82
    collider.shape = capsule
    collider.position.y = 0.91
    player_collider = collider
    player.add_child(collider)
    camera = Camera3D.new()
    camera.current = true
    camera.fov = 68
    add_child(camera)
    camera.top_level = true
    camera.global_position = player.global_position + Vector3(0, 3.0, camera_distance)
    camera.look_at(player.global_position + Vector3(0, 1.0, 0), Vector3.UP)

func _create_human_character(character_name: String, shirt_color: Color, pants_color: Color, shoe_color: Color, hair_color: Color) -> Node3D:
    var rig := Node3D.new()
    rig.name = character_name
    var skin := _material(Color("#c98e69"))
    var shirt := _material(shirt_color)
    var pants := _material(pants_color)
    var shoes := _material(shoe_color)
    var hair := _material(hair_color)
    var dark := _material(Color("#211b1b"))
    _add_capsule_part(rig, "Torso", Vector3(0, 1.16, 0), 0.28, 0.72, shirt)
    _add_box_part(rig, "Pelvis", Vector3(0, 0.76, 0), Vector3(0.43, 0.28, 0.25), pants)
    _add_capsule_part(rig, "Neck", Vector3(0, 1.58, 0), 0.105, 0.22, skin)
    _add_sphere_part(rig, "Head", Vector3(0, 1.78, 0), Vector3(0.25, 0.31, 0.235), skin)
    _add_sphere_part(rig, "Hair", Vector3(0, 1.98, 0.025), Vector3(0.255, 0.13, 0.24), hair)
    _add_sphere_part(rig, "Ear_L", Vector3(-0.255, 1.78, 0), Vector3(0.055, 0.085, 0.07), skin)
    _add_sphere_part(rig, "Ear_R", Vector3(0.255, 1.78, 0), Vector3(0.055, 0.085, 0.07), skin)
    _add_sphere_part(rig, "Eye_L", Vector3(-0.09, 1.81, -0.205), Vector3(0.027, 0.035, 0.018), dark)
    _add_sphere_part(rig, "Eye_R", Vector3(0.09, 1.81, -0.205), Vector3(0.027, 0.035, 0.018), dark)
    _add_box_part(rig, "Belt", Vector3(0, 0.88, -0.005), Vector3(0.44, 0.065, 0.265), dark)
    var arms: Array[Node3D] = []
    for side in [-1.0, 1.0]:
        var arm := Node3D.new()
        arm.position = Vector3(side * 0.34, 1.43, 0)
        rig.add_child(arm)
        _add_capsule_part(arm, "UpperArm", Vector3(0, -0.22, 0), 0.105, 0.52, shirt)
        _add_sphere_part(arm, "Elbow", Vector3(0, -0.46, 0), Vector3(0.105, 0.11, 0.105), skin)
        _add_capsule_part(arm, "Forearm", Vector3(0, -0.62, 0), 0.082, 0.38, skin)
        _add_sphere_part(arm, "Hand", Vector3(0, -0.84, -0.005), Vector3(0.09, 0.105, 0.075), skin)
        arms.append(arm)
    var legs: Array[Node3D] = []
    for side in [-1.0, 1.0]:
        var leg := Node3D.new()
        leg.position = Vector3(side * 0.13, 0.72, 0)
        rig.add_child(leg)
        _add_capsule_part(leg, "Thigh", Vector3(0, -0.20, 0), 0.135, 0.52, pants)
        _add_sphere_part(leg, "Knee", Vector3(0, -0.43, -0.005), Vector3(0.125, 0.13, 0.13), pants)
        _add_capsule_part(leg, "Shin", Vector3(0, -0.64, 0), 0.095, 0.43, pants)
        _add_box_part(leg, "Shoe", Vector3(0, -0.91, -0.065), Vector3(0.22, 0.13, 0.34), shoes)
        legs.append(leg)
    rig.set_meta("arm_pivots", arms)
    rig.set_meta("leg_pivots", legs)
    rig.set_meta("walk_phase", 0.0)
    return rig

func _add_capsule_part(parent: Node3D, part_name: String, pos: Vector3, radius: float, height: float, material: Material) -> MeshInstance3D:
    var part := MeshInstance3D.new()
    part.name = part_name
    var mesh := CapsuleMesh.new()
    mesh.radius = radius
    mesh.height = height
    part.mesh = mesh
    part.position = pos
    part.material_override = material
    parent.add_child(part)
    return part

func _add_sphere_part(parent: Node3D, part_name: String, pos: Vector3, dimensions: Vector3, material: Material) -> MeshInstance3D:
    var part := MeshInstance3D.new()
    part.name = part_name
    var mesh := SphereMesh.new()
    mesh.radius = 0.5
    mesh.height = 1.0
    part.mesh = mesh
    part.position = pos
    part.scale = dimensions * 2.0
    part.material_override = material
    parent.add_child(part)
    return part

func _add_box_part(parent: Node3D, part_name: String, pos: Vector3, dimensions: Vector3, material: Material) -> MeshInstance3D:
    var part := MeshInstance3D.new()
    part.name = part_name
    var mesh := BoxMesh.new()
    mesh.size = dimensions
    part.mesh = mesh
    part.position = pos
    part.material_override = material
    parent.add_child(part)
    return part

func _animate_human(rig: Node3D, movement_speed: float, delta: float) -> void:
    if rig == null:
        return
    var phase := float(rig.get_meta("walk_phase", 0.0)) + delta * 8.0
    rig.set_meta("walk_phase", phase)
    var swing := sin(phase) * 0.58 * clampf(movement_speed / RUN_SPEED, 0.0, 1.0)
    var arms: Array = rig.get_meta("arm_pivots", [])
    var legs: Array = rig.get_meta("leg_pivots", [])
    if arms.size() == 2:
        arms[0].rotation.x = -swing
        arms[1].rotation.x = swing
    if legs.size() == 2:
        legs[0].rotation.x = swing
        legs[1].rotation.x = -swing

func _physics_process(delta: float) -> void:
    if player == null:
        return
    if active_vehicle != null:
        _drive_vehicle(delta)
    else:
        var axis := Vector2(
            float(controls["right"]) - float(controls["left"]),
            float(controls["back"]) - float(controls["forward"])
        )
        if axis.length() > 1.0:
            axis = axis.normalized()

        var forward := -camera.global_basis.z
        forward.y = 0.0
        forward = forward.normalized()
        var right := camera.global_basis.x
        right.y = 0.0
        right = right.normalized()
        var direction := (right * axis.x + forward * -axis.y).normalized()

        var speed := RUN_SPEED if controls["run"] else WALK_SPEED
        player.velocity.x = direction.x * speed if direction.length() > 0.01 else move_toward(player.velocity.x, 0.0, WALK_SPEED * delta * 3.0)
        player.velocity.z = direction.z * speed if direction.length() > 0.01 else move_toward(player.velocity.z, 0.0, WALK_SPEED * delta * 3.0)
        if not player.is_on_floor():
            player.velocity.y -= GRAVITY * delta
        if direction.length() > 0.1:
            player.rotation.y = atan2(-direction.x, -direction.z)
        player.move_and_slide()
    _animate_human(player_body_mesh, Vector2(player.velocity.x, player.velocity.z).length(), delta)
    _update_camera(delta)
    _check_job_distance()
    _update_civilians(delta)
    _update_police(delta)

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventScreenDrag:
        camera_yaw -= event.relative.x * 0.005
    elif event is InputEventKey and event.pressed and not event.echo:
        match event.keycode:
            KEY_W, KEY_UP: controls["forward"] = true
            KEY_S, KEY_DOWN: controls["back"] = true
            KEY_A, KEY_LEFT: controls["left"] = true
            KEY_D, KEY_RIGHT: controls["right"] = true
            KEY_SHIFT: controls["run"] = true
            KEY_SPACE: _jump()
            KEY_E: _interact()
            KEY_F: _attack()
            KEY_V: _toggle_vehicle()
    elif event is InputEventKey and not event.pressed:
        match event.keycode:
            KEY_W, KEY_UP: controls["forward"] = false
            KEY_S, KEY_DOWN: controls["back"] = false
            KEY_A, KEY_LEFT: controls["left"] = false
            KEY_D, KEY_RIGHT: controls["right"] = false
            KEY_SHIFT: controls["run"] = false

func _update_camera(delta: float) -> void:
    if camera == null or player == null:
        return
    var offset := Vector3(sin(camera_yaw) * camera_distance, 5.2, cos(camera_yaw) * camera_distance)
    var target_position := player.global_position + offset
    camera.global_position = camera.global_position.lerp(target_position, minf(1.0, delta * 7.0))
    camera.look_at(player.global_position + Vector3(0, 1.1, 0), Vector3.UP)

func _build_hud() -> void:
    var layer := CanvasLayer.new()
    layer.layer = 10
    add_child(layer)
    touch_root = Control.new()
    touch_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    layer.add_child(touch_root)

    var title := Label.new()
    title.text = "NYX CITY"
    title.position = Vector2(24, 18)
    title.add_theme_font_size_override("font_size", 28)
    title.add_theme_color_override("font_color", Color("#d8c5ff"))
    touch_root.add_child(title)

    status_label = Label.new()
    status_label.position = Vector2(24, 54)
    status_label.size = Vector2(720, 36)
    status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    status_label.add_theme_font_size_override("font_size", 16)
    status_label.add_theme_color_override("font_color", Color.WHITE)
    touch_root.add_child(status_label)

    wanted_label = Label.new()
    wanted_label.text = "PROCURADO: 0/5"
    wanted_label.position = Vector2(24, 100)
    wanted_label.add_theme_font_size_override("font_size", 16)
    wanted_label.add_theme_color_override("font_color", Color("#ffcf70"))
    touch_root.add_child(wanted_label)

    health_label = Label.new()
    health_label.text = "VIDA: 100%"
    health_label.position = Vector2(24, 126)
    health_label.add_theme_font_size_override("font_size", 16)
    health_label.add_theme_color_override("font_color", Color("#ff8f8f"))
    touch_root.add_child(health_label)

    var cash := Label.new()
    cash.name = "CashLabel"
    cash.text = "$ %d" % money
    cash.position = Vector2(1040, 22)
    cash.add_theme_font_size_override("font_size", 24)
    cash.add_theme_color_override("font_color", Color("#8df0bd"))
    touch_root.add_child(cash)

    _add_hold_button("▲", "forward", Vector2(92, -174), false)
    _add_hold_button("▼", "back", Vector2(92, -76), false)
    _add_hold_button("◀", "left", Vector2(24, -125), false)
    _add_hold_button("▶", "right", Vector2(160, -125), false)
    _add_hold_button("CORRER", "run", Vector2(250, -95), false)
    _add_action_button("PULAR", Vector2(-170, -190), _jump)
    _add_action_button("AÇÃO", Vector2(-170, -112), _interact)
    _add_action_button("GOLPE", Vector2(-170, -34), _attack)
    _add_action_button("EMPREGOS", Vector2(-330, -34), _show_jobs)
    _add_action_button("VEÍCULO", Vector2(-330, -112), _toggle_vehicle)

func _add_hold_button(caption: String, action: String, offset: Vector2, right_side: bool) -> void:
    var button := Button.new()
    button.text = caption
    button.size = Vector2(64, 64)
    if right_side:
        button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
    else:
        button.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
    button.position = offset
    button.modulate = Color(0.83, 0.75, 1.0, 0.88)
    touch_root.add_child(button)
    button.button_down.connect(func(): controls[action] = true)
    button.button_up.connect(func(): controls[action] = false)

func _add_action_button(caption: String, offset: Vector2, callback: Callable) -> void:
    var button := Button.new()
    button.text = caption
    button.size = Vector2(112, 62)
    button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
    button.position = offset
    button.modulate = Color(0.76, 0.64, 1.0, 0.94)
    touch_root.add_child(button)
    button.pressed.connect(callback)

func _jump() -> void:
    if player != null and player.is_on_floor():
        player.velocity.y = JUMP_VELOCITY

func _show_jobs() -> void:
    var menu := PopupMenu.new()
    menu.name = "JobSelection"
    menu.add_item("Entregador — $350", 0)
    menu.add_item("Motorista — $450", 1)
    menu.add_item("Coletor urbano — $400", 2)
    menu.add_item("Mecânico — $500", 3)
    menu.id_pressed.connect(_select_job)
    add_child(menu)
    menu.popup_centered(Vector2i(360, 220))

func _select_job(job_id: int) -> void:
    var jobs := [
        {"name": "Entregador", "payout": 350},
        {"name": "Motorista", "payout": 450},
        {"name": "Coletor urbano", "payout": 400},
        {"name": "Mecânico", "payout": 500}
    ]
    var selected: Dictionary = jobs[clampi(job_id, 0, jobs.size() - 1)]
    current_job = str(selected["name"])
    job_payout = int(selected["payout"])
    _set_status("%s selecionado. Vá até um marcador roxo e toque em AÇÃO para iniciar." % current_job)

func _interact() -> void:
    if not job_active:
        var nearest := _nearest_job_marker()
        if nearest == Vector3.INF:
            _set_status("Aproxime-se de um marcador roxo para pegar um serviço.")
            return
        if current_job.is_empty():
            current_job = "Entregador"
            job_payout = 350
        job_target = Vector3(48, 0, -18) if player.global_position.x < 0 else Vector3(-48, 0, -18)
        job_active = true
        _create_job_destination(job_target)
        _set_status("Serviço iniciado: %s. Siga até o marcador verde para receber $%d." % [current_job, job_payout])
    else:
        _check_job_distance(true)

func _check_job_distance(force_check: bool = false) -> void:
    if not job_active:
        return
    if player.global_position.distance_to(job_target) < 7.0:
        money += job_payout
        job_active = false
        if is_instance_valid(job_destination_marker):
            job_destination_marker.queue_free()
        job_destination_marker = null
        var cash_label := touch_root.get_node_or_null("CashLabel") as Label
        if cash_label:
            cash_label.text = "$ %d" % money
        _set_status("Serviço concluído! %s: você recebeu $%d. Escolha outro emprego." % [current_job, job_payout])
        current_job = ""
    elif force_check and player.global_position.distance_to(job_target) > 7.0:
        _set_status("O destino ainda está longe. Continue seguindo pela cidade.")

func _create_job_destination(pos: Vector3) -> void:
    if is_instance_valid(job_destination_marker):
        job_destination_marker.queue_free()
    job_destination_marker = MeshInstance3D.new()
    var beacon := CylinderMesh.new()
    beacon.top_radius = 1.0
    beacon.bottom_radius = 1.0
    beacon.height = 0.35
    job_destination_marker.mesh = beacon
    job_destination_marker.position = pos + Vector3(0, 0.3, 0)
    job_destination_marker.material_override = _material(Color("#38e08b"))
    add_child(job_destination_marker)
    _label_3d("DESTINO", pos + Vector3(0, 2.0, 0))

func _nearest_job_marker() -> Vector3:
    var markers := [Vector3(0, 0, 25), Vector3(-48, 0, -18), Vector3(48, 0, 48)]
    var nearest := Vector3.INF
    var best := 999999.0
    for marker in markers:
        var distance := player.global_position.distance_to(marker)
        if distance < best:
            best = distance
            nearest = marker
    return nearest if best < 9.0 else Vector3.INF

func _attack() -> void:
    if active_vehicle != null:
        _set_status("Saia do veículo para realizar ações a pé.")
        return
    var nearest: CharacterBody3D
    var best_distance := 3.2
    for npc in npc_nodes:
        if not is_instance_valid(npc):
            continue
        var distance := player.global_position.distance_to(npc.global_position)
        var toward := (npc.global_position - player.global_position).normalized()
        var facing := -player.global_basis.z
        if distance < best_distance and facing.dot(toward) > 0.15:
            nearest = npc
            best_distance = distance
    if nearest == null:
        _set_status("Nenhum personagem ao alcance. Aproxime-se e fique de frente.")
        return
    var hp := int(nearest.get_meta("health", 100)) - 35
    nearest.set_meta("health", hp)
    wanted_level = mini(5, wanted_level + 1)
    wanted_label.text = "PROCURADO: %d/5" % wanted_level
    if hp <= 0:
        npc_nodes.erase(nearest)
        nearest.queue_free()
        _set_status("Personagem nocauteado. Atenção: seu nível de procurado aumentou.")
    else:
        _set_status("Golpe acertou! Vida do personagem: %d%%. Procurado: %d/5." % [hp, wanted_level])

func _spawn_vehicles() -> void:
    _create_vehicle(Vector3(5.0, 0.55, 10.0), Color("#d83f58"), "NYX SPORT")
    _create_vehicle(Vector3(-5.0, 0.55, 10.0), Color("#3d8ed8"), "NYX SEDAN")
    _create_vehicle(Vector3(10.0, 0.55, -12.0), Color("#e0b84c"), "NYX TAXI")

func _create_vehicle(pos: Vector3, paint: Color, label: String) -> void:
    var car := CharacterBody3D.new()
    car.name = label.replace(" ", "_")
    car.position = pos
    var body := MeshInstance3D.new()
    var box := BoxMesh.new()
    box.size = Vector3(2.0, 0.85, 3.7)
    body.mesh = box
    body.position.y = 0.55
    body.material_override = _material(paint)
    car.add_child(body)
    var cabin := MeshInstance3D.new()
    var cabin_mesh := BoxMesh.new()
    cabin_mesh.size = Vector3(1.65, 0.65, 1.8)
    cabin.mesh = cabin_mesh
    cabin.position = Vector3(0, 1.22, -0.15)
    cabin.material_override = _material(Color("#253044"))
    car.add_child(cabin)
    for wheel_x in [-0.92, 0.92]:
        for wheel_z in [-1.18, 1.18]:
            var wheel := MeshInstance3D.new()
            var wheel_mesh := CylinderMesh.new()
            wheel_mesh.top_radius = 0.34
            wheel_mesh.bottom_radius = 0.34
            wheel_mesh.height = 0.22
            wheel.mesh = wheel_mesh
            wheel.rotation.z = PI / 2.0
            wheel.position = Vector3(wheel_x, 0.34, wheel_z)
            wheel.material_override = _material(Color("#151922"))
            car.add_child(wheel)
    var collider := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = Vector3(2.0, 1.3, 3.7)
    collider.shape = shape
    collider.position.y = 0.7
    car.add_child(collider)
    add_child(car)
    vehicles.append(car)
    _label_3d(label, pos + Vector3(0, 2.2, 0))

func _toggle_vehicle() -> void:
    if active_vehicle == null:
        var nearest: CharacterBody3D
        var best := 7.0
        for car in vehicles:
            if not is_instance_valid(car):
                continue
            var distance := player.global_position.distance_to(car.global_position)
            if distance < best:
                best = distance
                nearest = car
        if nearest == null:
            _set_status("Chegue perto de um veículo para entrar.")
            return
        active_vehicle = nearest
        vehicle_speed = 0.0
        player_body_mesh.visible = false
        player_collider.disabled = true
        player.global_position = active_vehicle.global_position
        _set_status("Você entrou no veículo. Use os controles de direção e toque em VEÍCULO para sair.")
    else:
        player.global_position = active_vehicle.global_position + active_vehicle.global_basis.x * 2.2 + Vector3.UP
        player_body_mesh.visible = true
        player_collider.disabled = false
        active_vehicle = null
        vehicle_speed = 0.0
        _set_status("Você saiu do veículo.")

func _drive_vehicle(delta: float) -> void:
    var throttle := float(controls["forward"]) - float(controls["back"])
    var steering := float(controls["right"]) - float(controls["left"])
    if abs(throttle) > 0.01:
        vehicle_speed = move_toward(vehicle_speed, throttle * 18.0, 12.0 * delta)
    else:
        vehicle_speed = move_toward(vehicle_speed, 0.0, 5.0 * delta)
    if abs(vehicle_speed) > 0.4:
        active_vehicle.rotation.y -= steering * delta * sign(vehicle_speed) * 1.45
    var forward := -active_vehicle.global_basis.z
    active_vehicle.velocity.x = forward.x * vehicle_speed
    active_vehicle.velocity.z = forward.z * vehicle_speed
    active_vehicle.velocity.y -= GRAVITY * delta
    active_vehicle.move_and_slide()
    player.global_position = active_vehicle.global_position

func _spawn_civilians() -> void:
    var positions := [
        Vector3(-12, 0, -18), Vector3(12, 0, -22), Vector3(-25, 0, 12),
        Vector3(25, 0, 12), Vector3(-42, 0, 35), Vector3(42, 0, -5),
        Vector3(0, 0, 42), Vector3(0, 0, -42)
    ]
    var colors := [Color("#e4b58b"), Color("#8ab4d8"), Color("#d8a0c0"), Color("#a6c58a")]
    for i in range(positions.size()):
        var npc := CharacterBody3D.new()
        npc.name = "Civilian_%02d" % i
        npc.position = positions[i]
        npc.add_to_group("npc")
        npc.set_meta("health", 100)
        npc.set_meta("direction", Vector3.RIGHT if i % 2 == 0 else Vector3.LEFT)
        var mesh_node := MeshInstance3D.new()
        var capsule_mesh := CapsuleMesh.new()
        capsule_mesh.radius = 0.34
        capsule_mesh.height = 1.65
        mesh_node.mesh = capsule_mesh
        mesh_node.position.y = 0.9
        mesh_node.material_override = _material(colors[i % colors.size()])
        npc.add_child(mesh_node)
        var collider := CollisionShape3D.new()
        var capsule_shape := CapsuleShape3D.new()
        capsule_shape.radius = 0.34
        capsule_shape.height = 1.65
        collider.shape = capsule_shape
        collider.position.y = 0.9
        npc.add_child(collider)
        add_child(npc)
        npc_nodes.append(npc)

func _update_civilians(delta: float) -> void:
    for npc in npc_nodes:
        if not is_instance_valid(npc):
            continue
        if active_vehicle != null and npc.global_position.distance_to(active_vehicle.global_position) < 2.0:
            continue
        var direction: Vector3 = npc.get_meta("direction")
        npc.velocity.x = direction.x * 1.0
        npc.velocity.z = direction.z * 1.0
        npc.velocity.y -= GRAVITY * delta
        npc.move_and_slide()
        if abs(npc.position.x) > 55.0:
            npc.set_meta("direction", -direction)

func _update_police(delta: float) -> void:
    if wanted_level <= 0:
        if is_instance_valid(police_unit):
            police_unit.queue_free()
        police_unit = null
        return
    if not is_instance_valid(police_unit):
        police_unit = CharacterBody3D.new()
        police_unit.name = "PoliceOfficer"
        police_unit.position = player.global_position + Vector3(18, 0, 18)
        var officer_mesh := MeshInstance3D.new()
        var officer_capsule := CapsuleMesh.new()
        officer_capsule.radius = 0.38
        officer_capsule.height = 1.8
        officer_mesh.mesh = officer_capsule
        officer_mesh.position.y = 0.95
        officer_mesh.material_override = _material(Color("#315f9e"))
        police_unit.add_child(officer_mesh)
        var officer_collider := CollisionShape3D.new()
        var officer_shape := CapsuleShape3D.new()
        officer_shape.radius = 0.38
        officer_shape.height = 1.8
        officer_collider.shape = officer_shape
        officer_collider.position.y = 0.95
        police_unit.add_child(officer_collider)
        add_child(police_unit)
        _set_status("Você está sendo procurado! Um policial foi enviado para interceptar você.")
    var chase_target := player.global_position
    if active_vehicle != null:
        chase_target = active_vehicle.global_position
    var chase := chase_target - police_unit.global_position
    chase.y = 0.0
    if chase.length() > 1.8:
        var direction := chase.normalized()
        police_unit.velocity.x = direction.x * 4.2
        police_unit.velocity.z = direction.z * 4.2
        police_unit.rotation.y = atan2(-direction.x, -direction.z)
    else:
        police_unit.velocity.x = 0.0
        police_unit.velocity.z = 0.0
        police_hit_cooldown = maxf(0.0, police_hit_cooldown - delta)
        if police_hit_cooldown <= 0.0:
            police_hit_cooldown = 2.5
            player_health = maxi(0, player_health - 10)
            health_label.text = "VIDA: %d%%" % player_health
            _set_status("A polícia alcançou você! Sua vida caiu para %d%%." % player_health)
            if player_health <= 0:
                player_health = 100
                wanted_level = 0
                player.global_position = Vector3(0, 1, 12)
                health_label.text = "VIDA: 100%"
                wanted_label.text = "PROCURADO: 0/5"
                _set_status("Você foi levado ao hospital. Vida restaurada e nível de procurado removido.")
    police_unit.velocity.y -= GRAVITY * delta
    police_unit.move_and_slide()

func _make_job_marker(pos: Vector3) -> void:
    var marker := MeshInstance3D.new()
    var cylinder := CylinderMesh.new()
    cylinder.top_radius = 1.2
    cylinder.bottom_radius = 1.2
    cylinder.height = 0.25
    marker.mesh = cylinder
    marker.position = pos + Vector3(0, 0.35, 0)
    marker.material_override = _material(Color("#a78bfa"))
    add_child(marker)
    _label_3d("EMPREGOS", pos + Vector3(0, 2.0, 0))

func _make_landmark(label: String, pos: Vector3, size: Vector3, color: Color) -> void:
    _solid_box(label, pos + Vector3(0, size.y / 2.0, 0), size, color)
    _label_3d(label, pos + Vector3(0, size.y + 1.0, 0))

func _solid_box(label: String, pos: Vector3, size: Vector3, color: Color) -> void:
    var body := StaticBody3D.new()
    body.name = label
    body.position = pos
    var mesh_instance := MeshInstance3D.new()
    var box := BoxMesh.new()
    box.size = size
    mesh_instance.mesh = box
    mesh_instance.material_override = _material(color)
    body.add_child(mesh_instance)
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = size
    collision.shape = shape
    body.add_child(collision)
    add_child(body)

func _label_3d(value: String, pos: Vector3) -> void:
    var label := Label3D.new()
    label.text = value
    label.position = pos
    label.font_size = 32
    label.outline_size = 8
    label.modulate = Color.WHITE
    add_child(label)

func _material(color: Color) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.roughness = 0.82
    return material

func _set_status(message: String) -> void:
    if status_label:
        status_label.text = message
