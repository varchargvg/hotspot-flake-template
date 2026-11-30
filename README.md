
# nixos hotspot template flake



## Warnings

This repo is just a Template which worked for my system which had some hardcoded values, it may not work for everyone
The hotspot does not start on boot.


## Gist

A NixOS module that shares your Wi-Fi connection as a hotspot **from the same
Wi-Fi card**, so you can be connected to a network (for example a hostel,
dorm or office Wi-Fi) and share it with a phone or another laptop at the
same time.

It works by creating a virtual access-point interface (`ap0`) on the same
radio and placing it on the same channel as the network you are connected to.
NetworkManager's `shared` mode then handles DHCP, DNS and NAT for the clients.

## Why this exists

Many Wi-Fi cards can act as a client and an access point at once, but only if
both use the **same channel**. Tools that start a hotspot on a fixed channel
can knock the card off its own network. This module reads the channel of the
connection you are on and starts the hotspot on that channel.

## Requirements

- NixOS with flakes enabled
- NetworkManager (`networking.networkmanager.enable = true`)
- A Wi-Fi card that supports AP mode alongside client mode on one channel

Check your card with:

```bash
nix shell nixpkgs#iw -c iw list | grep -A8 "valid interface combinations"
```

You want a line like `#{ managed } <= 1, #{ AP } <= 1, total <= 2`. A limit
of `#channels <= 1` is fine and is what this module is built for. It was
written and tested on a Realtek RTL8852BE (Dell Inspiron 15 3531).

## What is in this repo

| File | Purpose |
| --- | --- |
| `flake.nix` | Exposes the module as `nixosModules.default` |
| `hotspot.nix` | NixOS module: NetworkManager profile, firewall rules, commands |
| `hotspot-start.sh` | Script behind `hotspot-start` (reads channel, creates `ap0`, starts the AP) |
| `.gitignore` | Keeps `.env` files and build results out of git |

## Setup

### 1. Create the password file

The Wi-Fi password is not stored in this repo or in the Nix store. It is read
at runtime from a file only root can read.

```bash
sudo mkdir -p /etc/nixos-secrets
echo 'HOTSPOT_PSK=choose-a-strong-password' | sudo tee /etc/nixos-secrets/hotspot.env
sudo chmod 600 /etc/nixos-secrets/hotspot.env
```

The password must be at least 8 characters. Anyone who knows it can use your
connection, so pick something long.

### 2. Set your interface name

Find your Wi-Fi interface:

```bash
ip link
```

If it is not `wlp2s0`, change `PHY_IF` at the top of `hotspot-start.sh`.

### 3. Add the flake to your system

In your main `flake.nix`:

```nix
{
  inputs.hotspot.url = "github:<your-username>/nixos-hotspot";
  # or, for a local checkout:
  # inputs.hotspot.url = "git+file:///home/<you>/Projects/nixos-hotspot";

  outputs = { self, nixpkgs, ... }@inputs: {
    nixosConfigurations.<host> = nixpkgs.lib.nixosSystem {
      modules = [
        ./configuration.nix
        inputs.hotspot.nixosModules.default
      ];
    };
  };
}
```

`outputs` must receive `inputs` (the `@inputs` above) for the module line to
work. Then rebuild:

```bash
nix flake update hotspot
sudo nixos-rebuild switch --flake .#<host>
```

Run `nix flake update hotspot` again after you change this repo, otherwise
your `flake.lock` keeps pointing at the older version.

## Usage

1. Connect to the Wi-Fi you want to share. Log in at its portal if it has one.
2. Check that you are online: `ping -c 3 1.1.1.1`
3. Start the hotspot:

   ```bash
   sudo hotspot-start
   ```

   It prints the frequency and channel it detected and ends with
   `Hotspot successfully started.`

4. Join the hotspot from your phone with the name and password you set.
5. Stop it when you are done:

   ```bash
   sudo hotspot-stop
   ```




