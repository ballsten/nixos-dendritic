# printing

Printing to network printers with CUPS, without drivers.

| | |
|---|---|
| Module | `modules/features/printing.nix` |
| Aspects | `nixos.printing` |
| Hosts | All, through `workstation` |
| Inputs | None |
| Persists | Nothing |
| Secrets | None |

## How it works

Printers that support AirPrint or IPP Everywhere advertise themselves over
mDNS. Avahi finds them, and CUPS lists them in print dialogs and makes a
temporary queue when one is used. Nothing is set up by hand, and there is
no queue to keep in `/persist`. See
[0056](../decisions/0056-driverless-printing.md).

The printer at home is a Brother MFC-L2750DW: mono laser, A4, two-sided.

## Printing from a terminal

```sh
lpstat -e                                   # printers CUPS can find
lp -d <name> file.pdf
lp -d <name> -o sides=two-sided-long-edge file.pdf
lpstat -o                                   # jobs still waiting
```

## When the printer is missing

- The host has to be on the same network as the printer. mDNS doesn't
  cross into guest networks or other subnets.
- `nix shell nixpkgs#avahi -c avahi-browse -rt _ipp._tcp` shows what
  Avahi sees. If the printer isn't there, turn it off and on again.
- Jobs still waiting at shutdown are lost, as `/var/spool/cups` is wiped
  with the rest of `/`.

## Firewall

Avahi opens UDP port 5353 on every host, which discovery needs. CUPS
listens only on `localhost`, and no printer is shared. Avahi doesn't
publish anything about the host.

## Scanning

The Brother can also scan over the network, but this feature doesn't set
that up.
