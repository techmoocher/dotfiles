local keymap = vim.keymap


-- Jump one paragraph
keymap.set("n", "<C-Down>", "}", { desc = "Move down one paragraph" })
keymap.set("n", "<C-Up>", "{", { desc = "Move up one paragraph" })
keymap.set("i", "<C-Down>", "<C-o>}", { desc = "Move down one paragraph" })
keymap.set("i", "<C-Up>", "<C-o>{", { desc = "Move up one paragraph" })

-- File tabs (see lua/config/buffers.lua)
for i = 1, 5 do
  keymap.set("n", "<leader>" .. i, function() require("config.buffers").goto(i) end, { desc = "Go to file tab " .. i })
end
keymap.set("n", "[b", function() require("config.buffers").cycle(-1) end, { desc = "Previous open file" })
keymap.set("n", "]b", function() require("config.buffers").cycle(1) end, { desc = "Next open file" })
keymap.set("n", "<leader>bd", function() require("config.buffers").close() end, { desc = "Close file tab" })
