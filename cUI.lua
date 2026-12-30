local lgi = require("lgi")
local Gtk = lgi.require("Gtk", "3.0")

local M = {}

local PHI = (1 + math.sqrt(5)) / 2
local sphere_vertices = {
    {-1,  PHI,  0},
    { 1,  PHI,  0},
    {-1, -PHI,  0},
    { 1, -PHI,  0},
    { 0, -1,  PHI},
    { 0,  1,  PHI},
    { 0, -1, -PHI},
    { 0,  1, -PHI},
    { PHI, 0, -1},
    { PHI, 0,  1},
    {-PHI, 0, -1},
    {-PHI, 0,  1}
}

local sphere_faces = {
    {1, 12, 6}, {1, 6, 2}, {1, 2, 8}, {1, 8, 11}, {1, 11, 12},
    {2, 6, 10}, {6, 12, 5}, {12, 11, 3}, {11, 8, 7}, {8, 2, 9},
    {4, 10, 5}, {4, 5, 3}, {4, 3, 7}, {4, 7, 9}, {4, 9, 10},
    {5, 10, 6}, {3, 5, 12}, {7, 3, 11}, {9, 7, 8}, {10, 9, 2}
}

local function rotate_point(x, y, z, pitch, yaw, roll)
    pitch = pitch or 0
    yaw = yaw or 0
    roll = roll or 0

    local cy, sy = math.cos(yaw), math.sin(yaw)
    local x1 = x * cy + z * sy
    local z1 = -x * sy + z * cy

    local cp, sp = math.cos(pitch), math.sin(pitch)
    local y2 = y * cp - z1 * sp
    local z2 = y * sp + z1 * cp

    local cr, sr = math.cos(roll), math.sin(roll)
    return x1 * cr - y2 * sr, x1 * sr + y2 * cr, z2
end

for _, vertex in ipairs(sphere_vertices) do
    local length = math.sqrt(
        vertex[1] * vertex[1] +
        vertex[2] * vertex[2] +
        vertex[3] * vertex[3]
    )

    vertex[1] = vertex[1] / length
    vertex[2] = vertex[2] / length
    vertex[3] = vertex[3] / length
end

local function register_sphere_renderer(world)
    world.spawned_spheres = world.spawned_spheres or {}
    world.custom_draws = world.custom_draws or {}

    if world._cui_sphere_draw_registered then
        return
    end

    world._cui_sphere_draw_registered = true

    table.insert(world.custom_draws, function(render_list, project)
        for _, sphere in ipairs(world.spawned_spheres) do
            local radius = sphere.radius or 0.75
            local positions = {}

            for index, vertex in ipairs(sphere_vertices) do
                local rx, ry, rz = rotate_point(
                    vertex[1] * radius,
                    vertex[2] * radius,
                    vertex[3] * radius,
                    sphere.pitch,
                    sphere.yaw,
                    sphere.roll
                )
                positions[index] = {
                    sphere.x + rx,
                    sphere.y + ry,
                    sphere.z + rz
                }
            end

            for _, face in ipairs(sphere_faces) do
                local a = positions[face[1]]
                local b = positions[face[2]]
                local c = positions[face[3]]

                local abx, aby, abz =
                    b[1] - a[1], b[2] - a[2], b[3] - a[3]
                local acx, acy, acz =
                    c[1] - a[1], c[2] - a[2], c[3] - a[3]

                local nx = aby * acz - abz * acy
                local ny = abz * acx - abx * acz
                local nz = abx * acy - aby * acx

                local normal_length = math.sqrt(nx * nx + ny * ny + nz * nz)

                if normal_length > 0 then
                    nx, ny, nz =
                        nx / normal_length,
                        ny / normal_length,
                        nz / normal_length
                end

                local cx = (a[1] + b[1] + c[1]) / 3 - sphere.x
                local cy = (a[2] + b[2] + c[2]) / 3 - sphere.y
                local cz = (a[3] + b[3] + c[3]) / 3 - sphere.z

                if nx * cx + ny * cy + nz * cz < 0 then
                    nx, ny, nz = -nx, -ny, -nz
                end

                local light_dot =
                    nx * -0.35 + ny * -0.80 + nz * -0.48
                local brightness = 0.38 + 0.62 * math.max(0, light_dot)

                local pa_x, pa_y, pa_z = project(a[1], a[2], a[3])
                local pb_x, pb_y, pb_z = project(b[1], b[2], b[3])
                local pc_x, pc_y, pc_z = project(c[1], c[2], c[3])

                local points = {
                    {x = pa_x, y = pa_y, z = pa_z},
                    {x = pb_x, y = pb_y, z = pb_z},
                    {x = pc_x, y = pc_y, z = pc_z}
                }

                render_list[#render_list + 1] = {
                    points = points,
                    z = (pa_z + pb_z + pc_z) / 3,
                    color = {
                        math.min(1, sphere.r * brightness),
                        math.min(1, sphere.g * brightness),
                        math.min(1, sphere.b * brightness)
                    }
                }
            end
        end
    end)
end

local function get_spawn_position(world, half_width, half_height, half_depth, drop_height)
    local player = world.entities and world.entities[1]
    local camera = world.active_camera or {}

    local x = (player and tonumber(player.x)) or tonumber(camera.x) or 0
    local z = (player and tonumber(player.z)) or tonumber(camera.z) or 0
    local yaw = (player and tonumber(player.yaw)) or tonumber(camera.rot_y) or 0
    local spawn_dist = 3.0

    local spawn_x = x + math.sin(yaw) * spawn_dist
    local spawn_z = z + math.cos(yaw) * spawn_dist

    -- The ground is the first collider. Spawn objects just above its top
    -- instead of dropping them several metres and giving them a hard impact.
    local floor = world.colliders and world.colliders[1]
    local floor_top = floor and (floor.y - math.abs(floor.h or 0) * 0.5) or 2.0
    -- Spawn high enough for a short, visible drop and soft bounce.
    local spawn_y = floor_top - (half_height or 0.75) - (drop_height or 0.8)

    if floor then
        local margin_x = half_width or 0.5
        local margin_z = half_depth or 0.5
        local min_x = floor.x - math.abs(floor.w or 30) * 0.5 + margin_x
        local max_x = floor.x + math.abs(floor.w or 30) * 0.5 - margin_x
        local min_z = floor.z - math.abs(floor.d or 30) * 0.5 + margin_z
        local max_z = floor.z + math.abs(floor.d or 30) * 0.5 - margin_z
        spawn_x = math.max(min_x, math.min(max_x, spawn_x))
        spawn_z = math.max(min_z, math.min(max_z, spawn_z))
    end

    return spawn_x, spawn_y, spawn_z
end

function M.add_ui(win, drawing_area, world)
    register_sphere_renderer(world)
    world.wind = tonumber(world.wind) or 0

    local overlay = Gtk.Overlay()
    overlay:set_hexpand(true)
    overlay:set_vexpand(true)
    drawing_area:set_hexpand(true)
    drawing_area:set_vexpand(true)
    overlay:add(drawing_area)

    local ui_box = Gtk.Box()
    ui_box:set_orientation(Gtk.Orientation.VERTICAL)
    ui_box:set_halign(Gtk.Align.CENTER)
    ui_box:set_valign(Gtk.Align.END)
    ui_box:set_margin_bottom(30)
    ui_box:set_spacing(10)

    local creator_btn = Gtk.Button()
    creator_btn:set_label("Creator Panel")

    local btn_css = Gtk.CssProvider()
    btn_css:load_from_data([[
        button {
            background-color: rgba(60, 60, 60, 0.85);
            color: rgba(255, 255, 255, 1.0);
            font-weight: bold;
            font-size: 16px;
            letter-spacing: 2px;
            border-radius: 20px;
            padding: 8px 24px;
            border: 2px solid rgba(255, 255, 255, 0.2);
            text-shadow: 1px 1px 2px black;
            box-shadow: 0px 4px 6px rgba(0, 0, 0, 0.5);
        }
        button:hover {
            background-color: rgba(80, 80, 80, 0.9);
            border: 2px solid rgba(255, 255, 255, 0.5);
        }
        button:active {
            background-color: rgba(40, 40, 40, 1.0);
        }
    ]])
    creator_btn:get_style_context():add_provider(
        btn_css,
        Gtk.STYLE_PROVIDER_PRIORITY_USER
    )

    creator_btn.on_clicked = function()
        local dialog = Gtk.Window()
        dialog:set_title("Creator Menu")
        dialog:set_default_size(340, 380)
        dialog:set_transient_for(win)
        dialog:set_modal(true)
        dialog:set_position(Gtk.WindowPosition.CENTER_ON_PARENT)

        local dlg_box = Gtk.Box()
        dlg_box:set_orientation(Gtk.Orientation.VERTICAL)
        dlg_box:set_spacing(15)
        dlg_box:set_margin_top(20)
        dlg_box:set_margin_bottom(20)
        dlg_box:set_margin_start(20)
        dlg_box:set_margin_end(20)

        local function close_dialog()
            dialog:destroy()
            drawing_area:grab_focus()
        end

        local wind_label = Gtk.Label { label = "Wind strength  (-10 to +10)" }
        wind_label:set_xalign(0)

        local wind_adjustment = Gtk.Adjustment {
            lower = -10,
            upper = 10,
            step_increment = 0.5,
            page_increment = 1,
            value = math.max(-10, math.min(10, tonumber(world.wind) or 0))
        }
        local wind_spin = Gtk.SpinButton {
            adjustment = wind_adjustment,
            digits = 1,
            numeric = true,
            climb_rate = 0.5
        }
        wind_spin:set_tooltip_text("Negative pushes toward -X; positive pushes toward +X. Set 0 for no wind.")
        wind_spin.on_value_changed = function(widget)
            world.wind = math.max(-10, math.min(10, widget:get_value()))
            drawing_area:queue_draw()
        end

        local wind_hint = Gtk.Label { label = "Negative = -X   |   Positive = +X   |   0 = calm" }
        wind_hint:set_xalign(0)

        local spawn_cube_btn = Gtk.Button()
        spawn_cube_btn:set_label("Spawn Cube")

        spawn_cube_btn.on_clicked = function()
            local spawn_x, spawn_y, spawn_z = get_spawn_position(world, 0.9, 1.0, 0.9, 2.5)

            world.colliders = world.colliders or {}
            table.insert(world.colliders, {
                x = spawn_x,
                y = spawn_y,
                z = spawn_z,
                w = 1.5,
                h = 1.5,
                d = 1.5,
                r = math.random(),
                g = math.random(),
                b = math.random(),
                mass = 3.375,
                friction = 0.35,
                restitution = 0.18,
                vx = 0,
                vy = 0,
                vz = 0,
                -- Spawn upright and motionless. Rotation must come from
                -- collision impulses, not a scripted starting wobble.
                pitch = 0,
                yaw = 0,
                roll = 0,
                wx = 0,
                wy = 0,
                wz = 0,
                vp = 0,
                vr = 0
            })

            close_dialog()
        end

        local spawn_sphere_btn = Gtk.Button()
        spawn_sphere_btn:set_label("Spawn Sphere")

        spawn_sphere_btn.on_clicked = function()
            local spawn_x, spawn_y, spawn_z = get_spawn_position(world, 0.85, 0.85, 0.85, 0.8)

            world.spawned_spheres = world.spawned_spheres or {}
            table.insert(world.spawned_spheres, {
                x = spawn_x,
                y = spawn_y,
                z = spawn_z,
                radius = 0.85,
                mass = (4 / 3) * math.pi * (0.85 ^ 3),
                friction = 0.78,
                restitution = 0.55,
                r = math.random(),
                g = math.random(),
                b = math.random(),
                vx = 0,
                vy = 0,
                vz = 0,
                wx = 0,
                wy = 0,
                wz = 0,
                pitch = 0,
                yaw = 0,
                roll = 0
            })

            drawing_area:queue_draw()
            close_dialog()
        end

        local close_btn = Gtk.Button()
        close_btn:set_label("Close")
        close_btn.on_clicked = close_dialog

        dlg_box:pack_start(wind_label, false, false, 0)
        dlg_box:pack_start(wind_spin, false, false, 0)
        dlg_box:pack_start(wind_hint, false, false, 0)
        dlg_box:pack_start(spawn_cube_btn, false, false, 0)
        dlg_box:pack_start(spawn_sphere_btn, false, false, 0)
        dlg_box:pack_start(close_btn, false, false, 0)

        dialog:add(dlg_box)
        dialog:show_all()
    end

    ui_box:pack_start(creator_btn, false, false, 0)
    overlay:add_overlay(ui_box)

    for _, child in ipairs(win:get_children()) do
        win:remove(child)
    end
    win:add(overlay)

    drawing_area:set_can_focus(true)
    drawing_area:grab_focus()
end

return M
