# 0003: Router DMZ on the Gateway's IP; WAN ports declared in git

Status: accepted (2026-12-03)

## Context
Every port the internet reaches needed its own router forward, set by hand.
Overlapping rules went unnoticed: on 2026-12-02 about half of the IPv4 peer
connections to q3 arrived at the Gateway's IP instead of the node and were
dropped.

## Decision
The router's DMZ points at the Gateway's LB IP and has no other forwards.
Cilium answers on an LB IP only for the ports of Services that hold it and
drops the rest, so the Services sharing the Gateway's IP are the whole WAN
surface. A Service joins by carrying the Gateway's label (which puts it in the
Gateway's LB-IPAM pools) and the Gateway's LB-IPAM sharing key. Today that is
q1-q3's peer ports, as LoadBalancers that still keep their NodePort for IPv6
on the node's address.

Rejected:
- DMZ on the node: exposes everything listening on the host (SSH, the k3s API,
  the kubelet); the host firewall is off.
- One forwarded port range to the node: Kubernetes assigns NodePorts at
  random, so another Service's NodePort can land in the range and be exposed.
- UPnP: pods can't use it, and it lets any LAN device open ports.

## Consequences
- Opening or closing a WAN port is a PR, never a router change.
- A port forward to another LAN device (a TV, a console) still works: on
  typical routers, explicit forwards and UPnP mappings take precedence over
  the DMZ. It can't reuse a port the Gateway's IP serves.
- IPv6 is separate: the router's IPv6 firewall, not the DMZ, decides what
  reaches the node and the LB IPs.
