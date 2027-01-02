# 0056: Driverless printing, with printers discovered

- **Status:** Accepted, 2027-01-02

## Context

There is a Brother MFC-L2750DW on the home network. It supports AirPrint
and advertises itself over mDNS. `/` is wiped on every boot, so a queue
added by hand would be lost, and surface-laptop is often away from home.

## Decision

A [printing](../features/printing.md) feature in
[workstation](../features/workstation.md) turns on CUPS and Avahi and
declares no printer. CUPS makes a temporary queue for a discovered printer
when it is used. `cups-browsed`, which NixOS turns on along with Avahi, is
off.

## Consequences

- Any AirPrint or IPP Everywhere printer works, on any network, with
  nothing to configure or persist.
- Every host runs Avahi and accepts mDNS (UDP 5353), including on networks
  away from home.
- Printers that need a vendor driver, or that are on another subnet,
  won't appear.

## Alternatives considered

- **Declaring the printer** with `hardware.printers.ensurePrinters`: a
  fixed name and default, and no Avahi. But the driverless setup asks the
  printer for its capabilities each time CUPS starts, so CUPS fails to
  start when the printer is off or the laptop is elsewhere.
- **Brother's driver:** unfree, and adds nothing needed for printing.
- **`cups-browsed`:** makes permanent queues for the same printers CUPS
  already finds, and is one more daemon listening to the network.
