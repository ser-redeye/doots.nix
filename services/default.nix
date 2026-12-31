# Entry point for every service on hestia. Shared modules live
# in ./common. Each service is a self-contained ./<service>
# directory with its module and its service record.
{ ... }:

{
  imports = [
    ./common

    # Services, one line each. Removing a service means removing its line.
    ./actual
    ./wealthfolio
  ];
}
