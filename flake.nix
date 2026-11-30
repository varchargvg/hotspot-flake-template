{
  description = "Wi-Fi hotspot on the same card, via a virtual AP interface";

  outputs = { self }: {
    nixosModules.default = ./hotspot.nix;
    nixosModules.hotspot = ./hotspot.nix;
  };
}
