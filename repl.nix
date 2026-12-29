#! /usr/bin/env -S nix repl --extra-experimental-features "nix-command flakes" --file
let
  lib = (import <nixpkgs> { }).lib;
  test = "hi :3";
in
{
  rr = test;
}
