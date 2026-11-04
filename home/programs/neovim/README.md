# Neovim Module

The goal is to get my [Neovim config](https://github.com/ser-redeye/doots/tree/1c4d28919f4505949c8a1b307beca5800dfec8ab/.config/nvim) working on NixOS with **minimal effort**,
behaving exactly as it does today. Nix purity and best practices are deliberately
not used here. A proper, Nix-native rework is something I want. I intend to work
on it at a later point in time, while I revamp my whole Neovim setup.

My original conifg, is **copied verbatim** into `./nvim` and not translated into nix.
lazy.nvim, mason, mason-tool-installer and `:TSUpdate` keep installing plugins,
tools and parsers at runtime, the same as on any other system. Nix only provides:

1. Neovim itself (`programs.neovim`),
2. The external commands those managers shell out to (`extraPackages`),
   while my neovim setup depends on more packages than what is defined currently
   in `extraPackages`, like, git, curl, gnutar, gzip, ripgrep, fd.
   They are either provided by NixOS itself, or have been made available via
   `systemPackages` or `home.packages`.
3. A way for mason's prebuilt binaries to run on NixOS (`programs.nix-ld`).

> [!NOTE] Out-of-store symlink (`mkOutOfStoreSymlink`)
> `~/.config/nvim` points at the checkout, not `/nix/store`, so it stays writable.
> The checkout path is the `nix-configs` let-binding.
