# Architecture Decisions

## ADR-001: Transit VPC Pattern

**Decision:** Deploy C8000V instances in a dedicated transit VPC, peered to workload VPCs via VPC Peering with `export_custom_routes = true`.

**Rationale:** Isolates the routing appliance lifecycle from application workloads. Workload VPCs inherit on-premises routes automatically through custom route export without running any routing protocol. This decouples network operations from application platform teams.

**Trade-off:** Adds one VPC peering hop. Impact is negligible — GCP VPC Peering operates at the Andromeda fabric level with no measurable latency penalty.

---

## ADR-002: NCC Router Appliance over Static Routes

**Decision:** Use Network Connectivity Center (NCC) Router Appliance spokes with eBGP peering to Cloud Router instead of GCP static routes pointing to C8000V NICs.

**Rationale:** Static routes require manual updates when on-premises prefixes change, do not support failover (no health-check-backed next-hop for static routes pointing to an instance), and do not scale beyond a handful of prefixes. NCC + Cloud Router provides dynamic route learning, automatic propagation into the VPC route table via Andromeda, and health-aware failover through BFD-backed eBGP sessions.

---

## ADR-003: ILB as Next-Hop (not Instance-Based)

**Decision:** Use an Internal Passthrough Network Load Balancer (ILB) with `L3_DEFAULT` protocol as the traffic next-hop, rather than relying on equal-cost routes to individual C8000V instances.

**Rationale:** GCP VPC routing does not support ECMP for next-hops pointing to VM instances. Without an ILB, failover requires Cloud Router to withdraw routes from the failed peer and re-converge — which works but adds 30-90 seconds of convergence time. The ILB provides TCP health-check-driven failover in under 10 seconds and symmetric flow affinity via `CLIENT_IP_PROTO`.

---

## ADR-004: Explicit Interface Resources over for_each for Cloud Router

**Decision:** Cloud Router interfaces for the eBGP peers are created as two explicit resources (`c8000v_a`, `c8000v_b`) rather than using `for_each`.

**Rationale:** The `redundant_interface` attribute on `google_compute_router_interface` creates an explicit dependency from interface B to interface A. Using `for_each` with a conditional creates ordering ambiguity that Terraform's graph evaluator may not resolve deterministically. Explicit resources make the dependency graph unambiguous and the `terraform plan` output more readable for reviewers.

---

## ADR-005: Day-0 Bootstrap via Metadata

**Decision:** IOS-XE configuration is injected via Compute Engine instance metadata (`startup-config` key) using a Terraform `templatefile`.

**Rationale:** The C8000V reads the `startup-config` metadata key on first boot and applies it as the running configuration. This eliminates the need for a day-2 configuration management tool (Ansible, NSO) for initial deployment. Day-2 changes should still use a configuration management pipeline, but the day-0 bootstrap ensures the appliance is immediately operational with IPsec tunnels, BGP peering, and health-check responsiveness from first boot.

**Security consideration:** The IPsec pre-shared key is injected into metadata. In production, use `google_secret_manager_secret_version` with IAM-gated access from the C8000V service account, and have the bootstrap script fetch the PSK at runtime.

---

## ADR-006: Checkov Skip Justifications

The following Checkov policies are intentionally skipped for the C8000V instances. Each is architecturally required for a network virtual appliance:

| Check | Reason |
|---|---|
| CKV_GCP_32 | Project-wide SSH keys used for IOS-XE console access |
| CKV_GCP_35 | Serial port required for out-of-band IOS-XE troubleshooting |
| CKV_GCP_36 | IP forwarding is the core function of a routing appliance |
| CKV_GCP_38 | CSEK disk encryption incompatible with Marketplace images |
| CKV_GCP_39 | Cisco C8000V image does not support Shielded VM (no vTPM/Secure Boot) |
| CKV_GCP_40 | Public IP required as IPsec tunnel source endpoint |
