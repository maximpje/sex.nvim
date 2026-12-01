local Animation = {}

function round(x)
    return x > 0 and math.floor(x + 0.5) or math.ceil(x - 0.5)
end


local function swastika(x, y, t)

    -- points in a swastika
    local points = {{-1, 1}, {-1, 0}, {1, 0}, {1, -1}, {-1, -1}, {0, -1}, {0, 1}, {1, 1}}

    -- scale points
    -- scale constant
    local c = 20

    for i, point in ipairs(points) do
        points[i][1] = points[i][1] * c
        points[i][2] = points[i][2] * c
    end

    for i, point in ipairs(points) do
        local ox, oy = points[i][1], points[i][2]
        points[i][1] = ox * math.cos(t) - oy * math.sin(t)
        points[i][2] = ox * math.sin(t) + oy * math.cos(t)
    end

    local point_bool = false

    local eps = 1

    for i = 1, 7, 1 do
        if i==4 then
            goto continue
        end

        local p1 = points[i]
        local p2 = points[i+1]

        if x == p1[1] and y == p1[2] then
            return true
        end

        local cross = (x - p1[1]) * (p2[2] - p1[2]) - (y - p1[2]) * (p2[1] - p1[1])
        if math.abs(cross) > 40 then
            goto continue
        end

        if (math.min(p1[1], p2[1]) - eps <= x and x <= math.max(p1[1], p2[1]) + eps)
           and (math.min(p1[2], p2[2]) - eps <= y and y <= math.max(p1[2], p2[2]) + eps) then
            return true
        end

        ::continue::
    end

    return point_bool
end

-- in unicode 8 bits represent the braille characters which are 8 dots
-- this function takes advantage of that to generate the unicode character
local function get_symbol(d1, d2, d3, d4, d5, d6, d7, d8)
    local bits =
    (d1 ~= 0 and 1 or 0) +
    (d2 ~= 0 and 2 or 0) +
    (d3 ~= 0 and 4 or 0) +
    (d4 ~= 0 and 8 or 0) +
    (d5 ~= 0 and 16 or 0) +
    (d6 ~= 0 and 32 or 0) +
    (d7 ~= 0 and 64 or 0) +
    (d8 ~= 0 and 128 or 0)

    return vim.fn.nr2char(0x2800 + bits)
end

-- this is a function to test the thingy
local function condition(x, y, t)
    -- print(x .. " " .. y)
    if swastika(x,y,(-t%360)/100) then
        return 1
    else
        return 0
    end
end

-- gets the braille character at a position
local function get_char(x, y, t)
    local char

    x = x*2
    y = y*4

    local d1 = condition(x, y+3, t)
    local d2 = condition(x, y+2, t)
    local d3 = condition(x, y+1, t)
    local d4 = condition(x+1, y+3, t)
    local d5 = condition(x+1, y+2, t)
    local d6 = condition(x+1, y+1, t)
    local d7 = condition(x, y, t)
    local d8 = condition(x+1, y, t)

    -- char = symbols['b' .. d1 .. d2 .. d3 .. d4 .. d5 .. d6]

    char = get_symbol(d1, d2, d3, d4, d5, d6, d7, d8)

    -- print(d1, d2, d3, d4, d5, d6, d7, d8)

    return char
end

-- generates a table
local function create_frame(width, height, t)
    local frame = {}

    -- for every y a string is generated which is added to the frame table
    local y = 0
    while y < height do
        local x = 0
        local str = ''

        while x < width do
            -- get braille character for every x,y,t
            str = str .. get_char(x-(width/2), -y+(height/2), t)

            -- increment iterator
            x = x+1
        end

        -- add line to the table
        table.insert(frame, str)

        y = y+1
    end

    return frame
end

-- creates buffer and a window
local function create_window(buf, width, height)

    local window = vim.api.nvim_open_win(buf, false, {
        relative='win',
        width=width,
        height=height,
        col=vim.api.nvim_win_get_width(0),
        row=0,
        border={"╭", "─" ,"╮", "│", "╯", "─", "╰", "│"},
        anchor='NE',
        style='minimal',
        title=' animation ',
    })

    return window
end

-- recursive loop
local function animation_loop(buf, width, height, t)

    -- draw animation
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, create_frame(width, height, t))

    --next line
    vim.defer_fn(function()
        animation_loop(buf, width, height, t + 1)
        end, 16)
    end

    -- defines commands
    function Animation.setup(width, height)
        local window = nil

        -- open animation window
        vim.api.nvim_create_user_command('SexAnimate', function ()
            -- create buffer
            local buf = vim.api.nvim_create_buf(false, true)

            -- create window
            window = create_window(buf, width, height)

            -- start animation loop
            local t = 0
            animation_loop(buf, width, height, t)
        end, {})

        -- close animation window
        vim.api.nvim_create_user_command('SexAnimateClose', function ()
            if window~=nil then
                vim.api.nvim_win_close(window, true)
            end
        end, {})
    end

    return Animation
