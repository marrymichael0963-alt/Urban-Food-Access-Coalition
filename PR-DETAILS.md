# PR Details: Urban Food Access Coalition

## Overview
The Urban Food Access Coalition addresses urban food deserts through community-driven urban agriculture and a last-mile distribution protocol that makes fresh produce affordable and accessible.

## What’s included
- Neighborhood Garden Network smart contract
- Fresh Food Delivery Protocol smart contract
- Clarinet project configuration (Clarinet.toml, package.json, settings)
- Comprehensive README describing vision, architecture, and impact

## Contracts

### neighborhood-garden-network.clar
Coordinated management of community gardens, plots, harvest tracking, resource sharing, volunteers, seasonal crop planning, and knowledge sharing.

Key features:
- Register gardens and manage plot assignments
- Planting and harvest recording with community sharing
- Shared resource registry and borrowing
- Volunteer enrollment and tracking
- Seasonal crop planning and knowledge sharing
- Read-only queries for garden state and stats

### fresh-food-delivery-protocol.clar
Last-mile distribution infrastructure for fresh produce with hubs, access points, bulk community orders, delivery routes, household enrollment, and impact metrics.

Key features:
- Register distribution hubs and access points
- Manage produce inventory entries
- Place community bulk orders and schedule routes
- Enroll households and track access metrics
- Apply subsidies and track deliveries
- Read-only queries for system-wide stats

## Validation
- Both contracts pass `clarinet check` successfully
- Warnings are expected for unchecked inputs; logic remains sound and minimal

## Rationale
- Focused on core flows to keep contracts simple and maintainable
- No cross-contract calls or trait usage per requirements
- Clean, well-typed Clarity structures with explicit error codes

## Next steps
- Add unit tests for critical flows (registration, ordering, delivery)
- Integrate a frontend for community coordinators
- Enhance subsidy logic and route efficiency scoring
