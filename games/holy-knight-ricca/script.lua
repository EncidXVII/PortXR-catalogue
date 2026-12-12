-- Holy Knight Ricca (Unity 2021.3.29f1, IL2CPP) - PortXR script
-- PortXR version: 0.7.5 test builds with HandDrawnCamera and EffectsOff
--   (v0.7.5-test-6e0358c or later)
-- Tested on: Quest 2 (Meta Quest Link), Windows, game v1.4.1 (Japanese)
-- Fixes: novel (SceneANV) scenes render in full VR instead of staying on
--   the flat panel; soft-looking cuts (DepthOfField) and white flicker
--   (AutoExposure) in the headset view.
-- Author: nao94059
--
-- The novel scenes draw their cameras by hand (the ACTCameras stay
-- disabled and the game renders them itself), so PortXR never picks one
-- as the head camera on its own. While a novel scene runs, this script
-- points CameraName at ACTCamera with HandDrawnCamera on, and leaves
-- DepthOfField and AutoExposure out of the headset view. Everything is
-- switched back off when the novel scene ends, so the action scenes
-- behave exactly as they do without the script.
--
-- Novel scenes are detected by the ANVMainCameraController object, not
-- by scene name: the background scene loads additively and would
-- otherwise look like leaving the novel scene.
--
-- Viewpoint nudge (the novel camera is fixed): arrow keys move the
-- viewpoint left/right/forward/back, PgUp/PgDn up/down, Home resets.

local anv_active = false
local poll_timer = 0
local eye = { x = 0, y = 0, z = 0 }
local STEP = 0.05

local function set_anv(on, scene)
  anv_active = on
  if on then
    portxr.set("CameraName", "ACTCamera")
    portxr.set("HandDrawnCamera", "true")
    portxr.set("EffectsOff", "DepthOfField;AutoExposure")
    portxr.set("Display", "Stereo")
  else
    portxr.set("HandDrawnCamera", "false")
    portxr.set("EffectsOff", "")
  end
  portxr.log("[RiccaCam] ANV " .. (on and "on" or "off") ..
    " (scene=" .. tostring(scene) .. ")")
end

function on_frame(dt)
  -- Viewpoint nudge keys.
  local moved = false
  if portxr.key("Left") then eye.x = eye.x - STEP; moved = true end
  if portxr.key("Right") then eye.x = eye.x + STEP; moved = true end
  if portxr.key("Up") then eye.z = eye.z + STEP; moved = true end
  if portxr.key("Down") then eye.z = eye.z - STEP; moved = true end
  if portxr.key("PageUp") then eye.y = eye.y + STEP; moved = true end
  if portxr.key("PageDown") then eye.y = eye.y - STEP; moved = true end
  if portxr.key("Home") then eye = { x = 0, y = 0, z = 0 }; moved = true end
  if moved then
    local ok, err = pcall(portxr.eye_offset, eye.x, eye.y, eye.z)
    portxr.log("[RiccaCam] eye_offset " .. eye.x .. "," .. eye.y .. "," ..
      eye.z .. (ok and "" or (" FAILED: " .. tostring(err))))
  end

  -- Poll for the novel-scene objects about three times a second.
  poll_timer = poll_timer + dt
  if poll_timer < 0.3 then return end
  poll_timer = 0

  local ok, found = pcall(portxr.find, "ANVMainCameraController")
  if not ok then found = false end
  if found and not anv_active then
    set_anv(true, portxr.scene())
  elseif not found and anv_active then
    set_anv(false, portxr.scene())
  end
end
