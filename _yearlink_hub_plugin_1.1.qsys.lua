--[[
================================================================================
  QSYS_YLINK_HTTP_CLIENT v1.1
  Yealink AVHub – Central Control REST API Plugin for Q-SYS
================================================================================

  AUTHOR:       [FBF*takouzlo / Erabytse]
  VERSION:      1.1.0
  DATE:         2026-07-20
  PROTOCOL:     HTTPS (REST / JSON)
  DEVICE:       Yealink AVHub
  DESCRIPTION:
    Provides token-authenticated control of Yealink AVHub cameras via the
    Central Control API. Supports camera selection, preset recall, PTZ
    movement, zoom, and system/camera information retrieval.

  CONTROLS REQUIRED (Q-SYS Designer):
    - Text Controller !!!
    - Controls.MuteButton          (Button)
    - Controls.PresetButton[1..4]  (Button array)
    - Controls.CamButton[1..3]     (Button array)
    - Controls.CtrlButton[1..5]    (Button array: up, right, down, left, home)
    - Controls.zoomButton[1..3]    (Button array: in, out, stop)
    - Controls.InfoTextBox[1..2]   (Text: sys info, cam list)
    - Controls.setterTextBox[1..2] (Text: IP address, password)
    - Controls.lockTextBox         (Text: status / error messages)

  CHANGELOG:
    1.1.0 - Restructured, fixed URL consistency, fixed JSON key spacing,
            added input validation, improved error handling.
    1.0.0 - Initial release.

================================================================================
--]]

-- ============================================================================
--  DEPENDENCIES
-- ============================================================================
local JSON = require('rapidjson')

-- ============================================================================
--  CONSTANTS & CONFIGURATION
-- ============================================================================

--- Default HTTPS port for Yealink AVHub Central Control API.
local DEFAULT_PORT = 443

--- Timer delays (in seconds) used during initialization sequencing.
local INIT_DELAY          = 3    -- Delay before Init() runs
local SYSINFO_DELAY       = 2    -- Delay before system info request
local CAMSINFO_DELAY      = 4    -- Delay before camera list request
local LOCKER_HIDE_DELAY   = 5    -- Duration to show validation warning

-- ============================================================================
--  CONTROL ALIASES
-- ============================================================================

-- Primary controls
local mute_button      = Controls.MuteButton

-- Preset buttons (1-4)
local presets = {
  Controls.PresetButton[1],
  Controls.PresetButton[2],
  Controls.PresetButton[3],
  Controls.PresetButton[4],
}

-- Camera select buttons (1-3)
local cams = {
  Controls.CamButton[1],
  Controls.CamButton[2],
  Controls.CamButton[3],
}

-- PTZ direction buttons: [1]=Up, [2]=Right, [3]=Down, [4]=Left, [5]=Home
local cammoves = {
  Controls.CtrlButton[1],
  Controls.CtrlButton[2],
  Controls.CtrlButton[3],
  Controls.CtrlButton[4],
  Controls.CtrlButton[5],
}

-- Zoom buttons: [1]=In, [2]=Out, [3]=Stop
local zooms = {
  Controls.zoomButton[1],
  Controls.zoomButton[2],
  Controls.zoomButton[3],
}

-- Info display controls
local info_sys = Controls.InfoTextBox[1]   -- System information
local info_cam = Controls.InfoTextBox[2]   -- Camera serial numbers

-- Configuration input controls
local ip_input       = Controls.setterTextBox[1]  -- AVHub IP address
local password_input = Controls.setterTextBox[2]  -- AVHub password
local locker         = Controls.lockTextBox        -- Status / error messages

-- ============================================================================
--  STATE VARIABLES
-- ============================================================================

local hub_ip       = nil       -- Resolved AVHub IP address (string)
local hub_port     = DEFAULT_PORT
local hub_password = nil       -- AVHub authentication password
local auth_token   = nil       -- Bearer token obtained from authentication
local is_authenticating = false -- Guard flag to prevent concurrent auth requests
local selected_sn  = nil       -- Currently selected camera serial number

-- ============================================================================
--  CAMERA SERIAL NUMBER MAP
--  Maps button index to the corresponding camera serial number.
--  Update these values to match your actual Yealink camera hardware.
-- ============================================================================

local CAMERA_SN_MAP = {
  [1] = "206174H100001036",   -- Camera 1
  [2] = "206174H100001074",   -- Camera 2
  [3] = "206174H100000040",   -- Camera 3
}

-- ============================================================================
--  UTILITY: BUILD FULL URL
-- ============================================================================

--- Constructs a full HTTPS URL from an API path.
-- @param path  string  The API endpoint path (e.g. "/centralcontrol/...")
-- @return      string  Fully qualified URL
local function build_url(path)
  return string.format("https://%s:%d%s", hub_ip, hub_port, path)
end

-- ============================================================================
--  UTILITY: BUILD COMMON HEADERS
-- ============================================================================

--- Returns the standard headers table with Bearer token authorization.
-- @return table  HTTP headers
local function auth_headers()
  return {
    ["Authorization"] = "Bearer " .. (auth_token or ""),
    ["Content-Type"]  = "application/json",
    ["charset"]       = "utf-8",
    ["accept"]        = "*/*",
  }
end

-- ============================================================================
--  HTTP CLIENT WRAPPERS
-- ============================================================================

--- Performs an authenticated GET request to the AVHub API.
-- @param path     string    API endpoint path
-- @param handler  function  EventHandler callback (tbl, code, data, errors)
local function http_get(path, handler)
  local url = build_url(path)
  print(string.format("[HTTP GET] %s", url))

  HttpClient.Download({
    Url          = url,
    Method       = "GET",
    Password     = hub_password,
    Headers      = auth_headers(),
    EventHandler = handler,
    Timeout      = 10,
  })
end

--- Performs an authenticated POST request to the AVHub API.
-- @param path     string    API endpoint path
-- @param body     string    JSON-encoded request body
-- @param handler  function  EventHandler callback
local function http_post(path, body, handler)
  local url = build_url(path)
  print(string.format("[HTTP POST] %s", url))

  HttpClient.Upload({
    Url          = url,
    Method       = "POST",
    Password     = hub_password,
    Headers      = auth_headers(),
    Data         = body,
    EventHandler = handler,
    Timeout      = 10,
  })
end

--- Performs an authenticated PATCH request to the AVHub API.
-- @param path     string    API endpoint path
-- @param body     string    JSON-encoded request body
-- @param handler  function  EventHandler callback
local function http_patch(path, body, handler)
  local url = build_url(path)
  print(string.format("[HTTP PATCH] %s", url))

  HttpClient.Upload({
    Url          = url,
    Method       = "PATCH",
    Password     = hub_password,
    Headers      = auth_headers(),
    Data         = body,
    EventHandler = handler,
    Timeout      = 10,
  })
end

-- ============================================================================
--  AUTHENTICATION
-- ============================================================================

--- Requests a new Bearer authentication token from the AVHub.
-- Sets the `is_authenticating` guard to prevent duplicate requests.
local function request_token()
  if is_authenticating then
    print("[AUTH] Authentication already in progress, skipping.")
    return
  end

  is_authenticating = true
  print("[AUTH] Requesting new authentication token...")

  local body = string.format('{"password": "%s"}', hub_password)
  local url  = build_url("/centralcontrol/authentication")

  HttpClient.Post({
    Url          = url,
    Data         = body,
    Headers      = { ["Content-Type"] = "application/json" },
    EventHandler = function(_tbl, code, data, errors)
      -- -----------------------------------------------------------
      --  Authentication Response Handler
      -- -----------------------------------------------------------
      print(string.format("[AUTH] Response Code: %d | Errors: %s",
            code, errors or "None"))
      print(string.format("[AUTH] Raw Data: %s", data or "(empty)"))

      if code == 200 then
        local ok, parsed = pcall(JSON.decode, data)

        if ok and parsed and parsed.data and parsed.data.token then
          auth_token = parsed.data.token
          is_authenticating = false
          print("[AUTH] Token successfully obtained.")
        else
          is_authenticating = false
          print("[AUTH] ERROR: Unable to parse token from response.")
        end
      else
        is_authenticating = false
        print("[AUTH] ERROR: Authentication failed (HTTP " .. tostring(code) .. ").")
        print("[AUTH] Please verify the IP address and password.")
      end
    end,
  })
end

-- ============================================================================
--  GENERIC API RESPONSE HANDLER
-- ============================================================================

--- Default event handler for API calls. Logs response data.
-- @param _tbl   table   HttpClient metadata (unused)
-- @param code   number  HTTP status code
-- @param data   string  Response body
-- @param errors string  Error description (if any)
local function default_response_handler(_tbl, code, data, errors)
  print(string.format("[API] HTTP %d | Errors: %s", code, errors or "None"))
  if code == 200 and data then
    print(string.format("[API] Response: %s", data))
  end
end

-- ============================================================================
--  EVENT HANDLERS: CAMERA SELECTION
-- ============================================================================

--- Wires up camera selection buttons.
-- Pressing a camera button sets `selected_sn` to the corresponding serial number.
for i = 1, #cams do
  cams[i].EventHandler = function()
    if cams[i].Boolean then
      selected_sn = CAMERA_SN_MAP[i]
      print(string.format("[CAM] Selected camera %d → SN: %s",
            i, tostring(selected_sn)))
    end
  end
end

-- ============================================================================
--  EVENT HANDLERS: PRESET RECALL
-- ============================================================================

--- Wires up preset buttons (1–4).
-- Sends a POST to recall the selected preset on the active camera.
for i = 1, #presets do
  presets[i].EventHandler = function()
    if presets[i].Boolean and selected_sn then
      local body = string.format(
        '{"id": %d, "sn": "%s"}', i, selected_sn
      )
      http_post("/centralcontrol/camera/preset", body, default_response_handler)
    elseif presets[i].Boolean then
      print("[PRESET] WARNING: No camera selected. Please select a camera first.")
    end
  end
end

-- ============================================================================
--  EVENT HANDLERS: ZOOM CONTROL
-- ============================================================================

--- Maps zoom button index to direction command.
local ZOOM_DIRECTIONS = { [1] = "in", [2] = "out", [3] = "stop" }

--- Wires up zoom buttons with auto-stop on release.
for i = 1, #zooms do
  zooms[i].EventHandler = function()
    local direction

    if zooms[i].Boolean then
      -- Button pressed → send zoom direction
      direction = ZOOM_DIRECTIONS[i] or "stop"
    else
      -- Button released → always send stop
      direction = "stop"
    end

    if selected_sn then
      local body = string.format(
        '{"direction": "%s", "sn": "%s"}', direction, selected_sn
      )
      http_post("/centralcontrol/camera/zoom", body, default_response_handler)
    end
  end
end

-- ============================================================================
--  EVENT HANDLERS: PTZ MOVEMENT
-- ============================================================================

--- Maps PTZ button index to direction command.
-- Index 5 (Home) uses the position reset endpoint instead.
local PTZ_DIRECTIONS = {
  [1] = "up",
  [2] = "right",
  [3] = "down",
  [4] = "left",
}

--- Wires up PTZ direction buttons and Home button.
for i = 1, #cammoves do
  cammoves[i].EventHandler = function()
    if cammoves[i].Boolean and selected_sn then

      if i <= 4 then
        -- Standard directional movement
        local body = string.format(
          '{"direction": "%s", "sn": "%s"}', PTZ_DIRECTIONS[i], selected_sn
        )
        http_post("/centralcontrol/camera/move", body, default_response_handler)
      else
        -- Home / Position reset (i == 5)
        local body = string.format(
          '{"x": 0.0, "y": 0.0, "z": 0.0, "sn": "%s"}', selected_sn
        )
        http_post("/centralcontrol/camera/position", body, default_response_handler)
      end

    elseif cammoves[i].Boolean then
      print("[PTZ] WARNING: No camera selected. Please select a camera first.")
    end
  end
end

-- ============================================================================
--  SYSTEM & CAMERA INFORMATION
-- ============================================================================

--- Parses and displays system information from the AVHub API response.
-- @param raw_data  string  Raw JSON response body
local function parse_system_info(raw_data)
  local ok, parsed = pcall(JSON.decode, raw_data)

  if not ok or not parsed or not parsed.data then
    print("[SYSINFO] ERROR: Failed to parse system info response.")
    return
  end

  local d = parsed.data
  info_sys.Choices = {
    d.model or "N/A",
    d.firmware or "N/A",
    d.macaddress or "N/A",
    d.serialnumber or "N/A",
  }

  print("[SYSINFO] System info updated successfully.")
end

--- Parses and displays the camera list from the AVHub API response.
-- @param raw_data  string  Raw JSON response body
local function parse_camera_list(raw_data)
  local ok, parsed = pcall(JSON.decode, raw_data)

  if not ok or not parsed or not parsed.data then
    print("[CAMS] ERROR: Failed to parse camera list response.")
    return
  end

  local sn_list = parsed.data["sn-list"]
  if sn_list and type(sn_list) == "table" then
    info_cam.Choices = sn_list
    print(string.format("[CAMS] Discovered %d camera(s).", #sn_list))
  else
    print("[CAMS] WARNING: No 'sn-list' found in response.")
  end
end

--- Requests system version information from the AVHub.
local function fetch_system_info()
  print("[SYSINFO] Requesting system information...")
  if not auth_token then
    print("[SYSINFO] SKIPPED: Not authenticated yet.")
    return
  end

  http_get("/centralcontrol/system/version", function(_tbl, code, data)
    if code == 200 then
      parse_system_info(data)
    end
  end)
end

--- Requests the list of connected cameras from the AVHub.
local function fetch_camera_list()
  print("[CAMS] Requesting camera list...")
  if not auth_token then
    print("[CAMS] SKIPPED: Not authenticated yet.")
    return
  end

  http_get("/centralcontrol/camera/list", function(_tbl, code, data)
    if code == 200 then
      parse_camera_list(data)
    end
  end)
end

-- ============================================================================
--  INPUT VALIDATION
-- ============================================================================

--- Validates that the user has provided a valid IP address and password.
-- Shows a warning message on the locker control if validation fails.
local function validate_inputs()
  local ip_val  = ip_input.String or ""
  local pwd_val = password_input.String or ""

  -- Reject empty inputs and localhost (not useful for network control)
  if ip_val == "" or ip_val == "127.0.0.1" or pwd_val == "" then
    locker.String = "Please provide a valid IP address and password."
    locker.IsInvisible = false
    print("[VALIDATION] Input check FAILED — missing IP or password.")

    -- Auto-hide the message after a delay
    Timer.CallAfter(function()
      locker.IsInvisible = true
    end, LOCKER_HIDE_DELAY)

    return false
  end

  locker.IsInvisible = true
  return true
end

-- ============================================================================
--  INITIALIZATION
-- ============================================================================

--- Main initialization function.
-- Reads configuration from controls, authenticates, and fetches device info.
local function init()
  print("========================================")
  print(" Yealink AVHub Plugin v1.1 — Init")
  print("========================================")

  -- Apply default status message
  locker.String = "Initializing..."

  -- Read and validate user inputs
  local ip_val  = ip_input.String or ""
  local pwd_val = password_input.String or ""

  if ip_val ~= "" and pwd_val ~= "" then
    hub_ip       = ip_val
    hub_port     = DEFAULT_PORT
    hub_password = pwd_val

    print(string.format("[INIT] Target: %s:%d", hub_ip, hub_port))

    -- Step 1: Authenticate
    request_token()

    -- Step 2: Fetch system info (after auth completes)
    Timer.CallAfter(function()
      fetch_system_info()
    end, SYSINFO_DELAY)

    -- Step 3: Fetch camera list
    Timer.CallAfter(function()
      fetch_camera_list()
    end, CAMSINFO_DELAY)
  else
    print("[INIT] No credentials configured. Awaiting user input.")
  end

  validate_inputs()
end

-- ============================================================================
--  BOOTSTRAP
--  Delayed start to allow Q-SYS runtime to fully initialize all controls.
-- ============================================================================

Timer.CallAfter(function()
  init()
end, INIT_DELAY)