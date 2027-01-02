_: {
  # Driverless printing (AirPrint / IPP Everywhere): Avahi finds printers on
  # the local network, and CUPS makes a temporary queue for one when it is
  # used. No printer is declared here. See docs/features/printing.md.
  flake.modules.nixos.printing = {
    services = {
      printing = {
        enable = true;
        # On by default with Avahi, but CUPS finds driverless printers by
        # itself; cups-browsed would only add a second, permanent queue for
        # each, from another daemon listening to the network.
        browsed.enable = false;
      };

      avahi = {
        enable = true;
        # Printers advertise a .local hostname, which CUPS has to resolve.
        nssmdns4 = true;
      };
    };
  };
}
