# Neovim configuration

## Container checks

Run checks from this directory. Use a disposable container and mount the
configuration read-only. Install check tools only inside the container.

Check Lua syntax without loading plugins:

```sh
rtk proxy docker run --rm \
  --mount "type=bind,src=$PWD,dst=/workspace,readonly" \
  --workdir /workspace alpine:3.22 sh -ec '
    apk add --no-cache neovim >/dev/null
    nvim --headless -u NONE -i NONE \
      -c "lua for _, path in ipairs(vim.fn.glob(\".config/nvim/**/*.lua\", false, true)) do local chunk, err = loadfile(path); if not chunk then print(err); vim.cmd(\"cquit 1\") end end" \
      -c "qa!"
  '
```
