extends Node3D

const WALK_SPEED := 5.2
const RUN_SPEED := 8.0
const GRAVITY := 18.0
const JUMP_VELOCITY := 6.0

var player: CharacterBody3D
var camera: Camera3D
var status_label: Label
var money := 2500
var current_job := ""
var job_target := Vector3.ZERO
var job_active := false
var controls := {"forward": false, "back": false, "left": false, "right": false, "run": false}
var touch_root: Control

func _ready() -> void:
    _build_world()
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

    var body := MeshInstance3D.new()
    var mesh := CapsuleMesh.new()
    mesh.radius = 0.42
    mesh.height = 1.8
    body.mesh = mesh
    body.position.y = 1.0
    body.material_override = _material(Color("#c4a7ff"))
    player.add_child(body)

    var collider := CollisionShape3D.new()
    var capsule := CapsuleShape3D.new()
    capsule.radius = 0.42
    capsule.height = 1.8
    collider.shape = capsule
    collider.position.y = 1.0
    player.add_child(collider)

    camera = Camera3D.new()
    camera.position = Vector3(0, 5.2, 8.5)
    camera.current = true
    camera.fov = 72
    player.add_child(camera)
    camera.look_at(Vector3(0, 1.0, 0), Vector3.UP)

func _physics_process(delta: float) -> void:
    if player == null:
        return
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
    _check_job_distance()

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventKey and event.pressed and not event.echo:
        match event.keycode:
            KEY_W, KEY_UP: controls["forward"] = true
            KEY_S, KEY_DOWN: controls["back"] = true
            KEY_A, KEY_LEFT: controls["left"] = true
            KEY_D, KEY_RIGHT: controls["right"] = true
            KEY_SHIFT: controls["run"] = true
            KEY_SPACE: _jump()
            KEY_E: _interact()
            KEY_F: _attack()
    elif event is InputEventKey and not event.pressed:
        match event.keycode:
            KEY_W, KEY_UP: controls["forward"] = false
            KEY_S, KEY_DOWN: controls["back"] = false
            KEY_A, KEY_LEFT: controls["left"] = false
            KEY_D, KEY_RIGHT: controls["right"] = false
            KEY_SHIFT: controls["run"] = false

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
    status_label.position = Vector2(24, 58)
    status_label.size = Vector2(620, 72)
    status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    status_label.add_theme_font_size_override("font_size", 16)
    status_label.add_theme_color_override("font_color", Color.WHITE)
    touch_root.add_child(status_label)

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
    var dialog := AcceptDialog.new()
    dialog.title = "CENTRAL DE EMPREGOS"
    dialog.dialog_text = "Escolha um serviço no ponto de emprego.\n\n• Entregador — $350\n• Motorista — $450\n• Coletor urbano — $400\n• Mecânico — $500\n\nAproxime-se de um marcador roxo e toque em AÇÃO para iniciar."
    add_child(dialog)
    dialog.popup_centered(Vector2i(520, 300))

func _interact() -> void:
    if not job_active:
        var nearest := _nearest_job_marker()
        if nearest == Vector3.INF:
            _set_status("Aproxime-se de um marcador roxo para pegar um serviço.")
            return
        current_job = "Entrega urbana"
        job_target = Vector3(48, 0, -18) if player.global_position.x < 0 else Vector3(-48, 0, -18)
        job_active = true
        _set_status("Serviço iniciado: Entrega urbana. Vá até o marcador verde no mapa.")
    else:
        _check_job_distance(true)

func _check_job_distance(force_check: bool = false) -> void:
    if not job_active:
        return
    if player.global_position.distance_to(job_target) < 7.0:
        money += 350
        job_active = false
        var cash_label := touch_root.get_node_or_null("CashLabel") as Label
        if cash_label:
            cash_label.text = "$ %d" % money
        _set_status("Entrega concluída! Você recebeu $350. Procure outro serviço.")
    elif force_check and player.global_position.distance_to(job_target) > 7.0:
        _set_status("O destino ainda está longe. Continue seguindo pela cidade.")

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
    _set_status("Ação de combate selecionada. Sistema de combate e NPCs será expandido na próxima etapa.")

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
