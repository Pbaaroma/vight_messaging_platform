# Vight Messaging Platfrom 

### Secure Real-Time Messaging with Network Monitoring and Performance Analysis

VIGHT is a secure real-time messaging platform developed to demonstrate how modern networking technologies work together to support communication between multiple users.

The project combines a React frontend, Rust backend, MongoDB database, Nginx reverse proxy, and Docker-based network infrastructure.

Beyond building a functional messaging application, our main focus was understanding what happens behind the scenes when messages travel across a network. We implemented authentication, WebSocket communication, HTTPS encryption, network segmentation, firewall rules, traffic monitoring, and automated recovery.

We also used Wireshark to examine network packets and conducted experiments involving latency, network delay, packet loss, and TCP retransmissions.

The goal was not simply to create a messaging application, but to build a system where we could observe, test, and analyze the networking technologies responsible for delivering messages.

---

## 1. Project Objectives

The primary objectives of VIGHT are:

- Develop a real-time messaging platform using WebSockets.
- Implement user authentication and persistent message storage.
- Secure browser-to-server communication using HTTPS/TLS.
- Configure Docker networking to separate application components.
- Implement routing and firewall rules to control network traffic.
- Monitor network traffic using Wireshark and tcpdump.
- Measure message delivery latency under different network conditions.
- Simulate network delays and packet loss.
- Analyze TCP retransmissions and reliable message delivery.
- Implement automated health monitoring and service recovery.

These objectives allow us to evaluate both the functionality of the messaging platform and the behavior of its underlying network infrastructure.

---

## 2. Technologies Used

| Technology | Purpose |
|---|---|
| React | Frontend user interface |
| TypeScript | Frontend application development |
| Vite | Frontend development and build tooling |
| Rust | Backend application development |
| Axum | HTTP API and WebSocket handling |
| MongoDB | Persistent data storage |
| Nginx | HTTPS reverse proxy |
| Docker | Containerization and network isolation |
| WebSockets | Real-time bidirectional communication |
| TCP/IP | Reliable network transport |
| TLS | Encryption between the browser and Nginx |
| Linux | Development and network configuration |
| Bash | Automation and security testing |
| Python | Message latency measurement |
| Wireshark | Network packet inspection |
| tcpdump | Network traffic capture |
| Linux `tc/netem` | Network delay and packet-loss simulation |
| Git/GitHub | Version control and collaboration |

---

## 3. System Architecture

VIGHT uses a multi-component architecture in which each service has a specific responsibility.

```text
                 VIGHT MESSAGING PLATFORM

                     User / Browser
                           |
                           |
                    HTTPS / WSS
                     Port 8443
                           |
                           v
                +---------------------+
                |    Nginx Proxy      |
                |                     |
                | HTTPS Termination   |
                | Reverse Proxy       |
                +---------------------+
                           |
                           |
                    HTTP / WebSocket
                      Port 8000
                           |
                           v
                +---------------------+
                |    Rust Backend     |
                |                     |
                | Authentication      |
                | REST API            |
                | WebSocket Server    |
                | Message Processing  |
                +---------------------+
                           |
                           |
                      MongoDB
                           |
                           v
                +---------------------+
                |   MongoDB Database  |
                |                     |
                | Users               |
                | Sessions            |
                | Messages            |
                +---------------------+
```

### Network Infrastructure

The Docker environment also contains a test client and router used for network experiments.

```text
                 Docker Network Infrastructure

               +----------------------+
               |    Test Client       |
               |  vight-client-test   |
               +----------------------+
                          |
                          |
                    Client Network
                    172.25.10.0/24
                          |
                          v
               +----------------------+
               |     VIGHT Router     |
               |     vight-router     |
               |                      |
               | Routing / Firewall   |
               +----------------------+
                          |
                          |
                      API Network
                    172.25.20.0/24
                          |
              +-----------+-----------+
              |                       |
              v                       v
       +-------------+         +-------------+
       | Rust API    |         | Nginx       |
       +-------------+         +-------------+
              |
              |
         DB Network
       172.25.30.0/24
              |
              v
       +-------------+
       | MongoDB     |
       +-------------+
```

This architecture allows us to test communication between services while controlling which networks can access specific components.

---

## 4. Main Features

### Real-Time Messaging

VIGHT supports real-time communication through WebSockets.

When a user sends a message:

1. The frontend sends the message through an authenticated WebSocket connection.
2. Nginx forwards the WebSocket traffic to the Rust backend.
3. The backend processes the message.
4. The message is stored in MongoDB.
5. The backend broadcasts the message to the appropriate connected users.
6. The receiving client displays the message.

WebSockets allow users to exchange messages without repeatedly making HTTP requests to check for new messages.

### User Authentication

VIGHT implements session-based authentication.

The backend verifies user credentials and creates a session that is used to authenticate subsequent requests.

WebSocket connections are also checked for valid authentication.

This helps prevent unauthenticated clients from accessing protected messaging functionality.

### Persistent Message Storage

MongoDB stores application data, including:

- User records
- Authentication sessions
- Messages

This allows messages to remain available after a user disconnects or refreshes the application.

### HTTPS and TLS

Nginx provides HTTPS access to the frontend and supports secure WebSocket connections.

The local development environment uses a self-signed TLS certificate.

HTTPS and WSS protect communication between the browser and Nginx.

**Security scope:** TLS terminates at Nginx. Communication from Nginx to the Rust backend occurs over the internal Docker network and is not independently TLS-encrypted.

### Docker Network Segmentation

VIGHT separates application components into different Docker networks.

The network configuration includes:

- Client network
- API network
- Database network

This allows us to control communication paths and evaluate network isolation.

### Firewall and Routing

The project includes Linux routing and firewall configuration.

The firewall rules are designed to:

- Allow authorized client-to-API communication.
- Allow established and related traffic.
- Block direct client access to the database network.
- Restrict other unauthorized forwarding.

We verified the firewall configuration using dedicated allow and deny tests.

### Automated Monitoring and Recovery

VIGHT includes scripts for monitoring service availability and recovering stopped services.

The health-check system verifies:

- Docker container status
- MongoDB connectivity
- Rust API availability
- HTTPS frontend availability

The recovery system can restart stopped services and restore network routing when necessary.

---

## 5. Project Structure

The main project components are organized as follows:

```text
vight_messaging_platform/
|
|-- frontend/
|   |-- src/
|   |-- package.json
|   `-- vite.config.ts
|
|-- backend/
|   |-- src/
|   |   |-- main.rs
|   |   `-- websocket/
|   |       `-- handler.rs
|   `-- Cargo.toml
|
|-- database/
|
|-- network/
|   |-- router/
|   |   `-- setup_routing.sh
|   `-- firewall/
|       `-- firewall_rules.sh
|
|-- security/
|   |-- nginx/
|   |   |-- Dockerfile
|   |   `-- nginx.conf
|   |
|   |-- tls/
|   |
|   `-- tests/
|       |-- allow_test.sh
|       |-- deny_test.sh
|       `-- tls_test.sh
|
|-- monitoring/
|   |-- scripts/
|   |   |-- capture_traffic.sh
|   |   `-- measure_latency.py
|   |
|   |-- captures/
|   `-- metrics/
|
|-- automation/
|   |-- health_check.sh
|   |-- auto_monitor.sh
|   |-- recovery.sh
|   `-- deploy.sh
|
|-- test_clients/
|
`-- .gitignore
```

The monitoring directories store locally generated packet captures and performance measurements. These files may not be included in the Git repository.

---

## 6. Running VIGHT

### Prerequisites

The development environment uses Ubuntu Linux.

Required tools include:

- Docker
- Docker Compose
- Git
- Node.js and npm
- Rust and Cargo
- Python 3
- Wireshark or tcpdump for packet analysis

### Clone the Repository

```bash
git clone https://github.com/Pbaaroma/vight_messaging_platform.git

cd vight_messaging_platform
```

### Configuration

VIGHT uses multiple Docker services and custom network configurations.

Before starting the application, ensure that the required Docker networks, containers, application configuration, and local TLS certificates have been configured.

The project currently uses a development/laboratory environment. Cloning the repository alone does not automatically recreate the complete running environment.

### Verify the Running System

After starting and configuring the VIGHT services, run:

```bash
./automation/health_check.sh
```

A successful health check confirms that the required containers are running and the database, API, and HTTPS frontend respond.

### Access the Application

In the configured local environment, open:

```text
https://localhost:8443
```

Because the development environment uses a self-signed certificate, the browser may display a certificate warning.

Only proceed past that warning when working with your own trusted local development environment.

---

## 7. Security Testing

VIGHT includes scripts for testing network access controls and HTTPS connectivity.

### Allowed Traffic Test

```bash
./security/tests/allow_test.sh
```

This test checks whether the permitted client-to-API communication path is accessible.

An HTTP 401 response from a protected API endpoint is expected when the request does not include valid authentication.

### Denied Traffic Test

```bash
./security/tests/deny_test.sh
```

This test evaluates whether the network configuration prevents unauthorized direct access to the database network.

Firewall packet counters were also examined to verify that the router's DROP rule was being exercised.

### TLS Verification

```bash
./security/tests/tls_test.sh
```

This test verifies HTTPS availability and the TLS handshake.

Testing confirmed that the frontend could be accessed through HTTPS and that the TLS connection could be established.

---

## 8. Network Monitoring

One of the major parts of VIGHT is analyzing the traffic generated by the messaging platform.

We used Wireshark and tcpdump to inspect communication between the different components.

### Wireshark Analysis

Wireshark was used to examine:

- TCP connection establishment
- TCP acknowledgments
- HTTP requests and responses
- WebSocket connection upgrades
- WebSocket message traffic
- TCP round-trip time
- TCP retransmissions
- Packet rates and network throughput

### Useful Wireshark Filters

**Rust backend traffic:**

```text
tcp.port == 8000
```

**WebSocket upgrade requests:**

```text
http.request.uri == "/ws"
```

**TCP retransmissions:**

```text
tcp.analysis.retransmission
```

**TCP round-trip time:**

```text
tcp.analysis.ack_rtt
```

**TCP analysis warnings:**

```text
tcp.analysis.flags
```

These filters helped us isolate specific network events during testing.

### Packet Capture

The project also includes a Bash script for collecting network traffic:

```bash
./monitoring/scripts/capture_traffic.sh
```

Captured packets can be opened in Wireshark for additional analysis.

**Note:** Packet captures may contain sensitive application traffic, including session information. They should be reviewed before being shared publicly.

---

## 9. Message Latency Testing

VIGHT includes a Python script that measures message delivery latency.

The script authenticates test clients, establishes WebSocket connections, sends test messages, and measures the time between sending a message and receiving it.

Run the script from the configured development environment:

```bash
test_clients/.venv/bin/python monitoring/scripts/measure_latency.py
```

The script requires the appropriate Python dependencies and valid test accounts.

Results are saved as CSV files in:

```text
monitoring/metrics/
```

### Performance Results

The following results were recorded during testing:

| Network Condition | Average Message Latency | Messages Delivered |
|---|---:|---:|
| Baseline | 1.320 ms | 10/10 |
| Simulated 50 ms delay | 101.736 ms | 10/10 |
| 5% packet loss — Run 1 | 42.815 ms | 10/10 |
| 5% packet loss — Run 2 | 21.907 ms | 10/10 |

These results demonstrate how network conditions can affect message delivery time.

The baseline test produced low application-level latency.

When a simulated 50 ms network delay was introduced, average message latency increased to approximately 102 ms.

During packet-loss testing, messages were still delivered in the recorded runs, but some experienced significant delays.

A separate 10% packet-loss experiment was also conducted, and its measurements were saved for analysis.

**Important:** These measurements reflect the specific local test environment and sample sizes. They should not be interpreted as guaranteed performance under all network conditions.

---

## 10. Packet-Loss Simulation

We used Linux traffic control (`tc`) with the `netem` module to simulate different network conditions.

The tests were applied to the Nginx container's network interface using a temporary network utility container.

### Example: Simulating 50 ms Delay

```bash
docker run --rm \
  --network container:vight-nginx \
  --cap-add NET_ADMIN \
  nicolaka/netshoot \
  tc qdisc replace dev eth0 root netem delay 50ms
```

### Example: Simulating 5% Packet Loss

```bash
docker run --rm \
  --network container:vight-nginx \
  --cap-add NET_ADMIN \
  nicolaka/netshoot \
  tc qdisc replace dev eth0 root netem loss 5%
```

### Example: Simulating 10% Packet Loss

```bash
docker run --rm \
  --network container:vight-nginx \
  --cap-add NET_ADMIN \
  nicolaka/netshoot \
  tc qdisc replace dev eth0 root netem loss 10%
```

These commands are intended for controlled testing in the VIGHT laboratory environment.

### Restoring Normal Network Conditions

After testing, remove the simulated impairment:

```bash
docker run --rm \
  --network container:vight-nginx \
  --cap-add NET_ADMIN \
  nicolaka/netshoot \
  tc qdisc del dev eth0 root
```

Verify the network configuration:

```bash
docker run --rm \
  --network container:vight-nginx \
  nicolaka/netshoot \
  tc qdisc show dev eth0
```

The restored configuration was verified with:

```text
qdisc noqueue 0: root refcnt 2
```

---

## 11. TCP Retransmission Analysis

TCP provides reliable, ordered delivery of data through mechanisms such as acknowledgments and retransmissions.

During our network experiments, Wireshark identified a suspected TCP retransmission between the Rust backend and Nginx.

The captured event included:

| Field | Observed Value |
|---|---|
| Packet number | 192 |
| Source | 172.25.20.2 |
| Destination | 172.25.20.4 |
| Protocol | TCP |
| Classification | TCP Retransmission |
| TCP payload length | 230 bytes |

This observation demonstrates how Wireshark can be used to identify potential retransmission events in the network.

However, a Wireshark retransmission classification alone does not establish exactly which earlier packet was lost or prove that a specific simulated loss event caused that retransmission.

---

## 12. Health Monitoring and Automatic Recovery

VIGHT includes automation scripts that help monitor the application and restore stopped services.

### Health Check

```bash
./automation/health_check.sh
```

The script verifies the operational status of the platform.

### Continuous Monitoring

```bash
./automation/auto_monitor.sh
```

This script can be used to monitor service availability repeatedly.

### Recovery

```bash
./automation/recovery.sh
```

The recovery script attempts to restore stopped services and reconfigure network routing when required.

During testing, we deliberately stopped a service and verified that the recovery process could restore availability.

### Final Health Verification

After completing the network experiments, the final health check returned:

```text
==================================
     VIGHT HEALTH MONITOR
==================================

Checking Docker containers...
[PASS] vight-mongodb is running
[PASS] vight-api is running
[PASS] vight-router is running
[PASS] vight-client-test is running
[PASS] vight-nginx is running

Checking MongoDB...
[PASS] MongoDB is responding

Checking Rust API...
[PASS] Rust API is responding (401 expected without login)

Checking HTTPS frontend...
[PASS] VIGHT HTTPS frontend is responding

VIGHT HEALTH CHECK: PASSED
```

This confirmed that the main services were operational after the network testing.

---

## 13. Challenges and Lessons Learned

Developing VIGHT involved more than implementing a messaging interface.

Some of the major challenges included:

**Docker networking and routing**

We had to configure communication between containers connected to different networks while ensuring that unauthorized traffic was restricted.

**WebSocket communication**

We worked on establishing and maintaining authenticated WebSocket connections through the Nginx reverse proxy.

**HTTPS and TLS**

Configuring Nginx to serve the frontend over HTTPS and correctly forward WebSocket connections required additional testing.

**Firewall verification**

We learned that an unsuccessful connection attempt does not automatically prove a specific firewall rule blocked the traffic. Inspecting routing paths and firewall counters helped us verify the actual behavior.

**Performance measurement**

We developed a method for measuring application-level message latency and compared the results under different network conditions.

**Packet analysis**

Wireshark helped us understand the difference between TCP-level measurements, application-level latency, and retransmission warnings.

**Service recovery**

We implemented monitoring and recovery scripts to reduce the amount of manual work required when a service stops.

Overall, this project helped us connect networking concepts learned in class with practical implementation and troubleshooting.

---

## 14. Current Limitations

VIGHT is a working academic development project, but it is not presented as a production-ready messaging service.

Current limitations include:

- The local environment uses a self-signed TLS certificate.
- TLS terminates at Nginx rather than extending across every internal connection.
- The system has been tested primarily in a controlled Docker environment.
- Performance results are based on small experimental samples.
- The full environment requires additional configuration beyond cloning the repository.
- The authentication cookie's secure-transport settings should be reviewed before production deployment.
- Additional security testing and larger-scale performance evaluation would be needed before public deployment.

These limitations provide opportunities for future development.

---

## 15. Future Improvements

Potential improvements include:

- Deploying the platform to a cloud environment.
- Automating the complete Docker deployment process.
- Improving certificate and session security configuration.
- Expanding automated integration testing.
- Adding larger-scale concurrent-user performance tests.
- Creating a dashboard for live network metrics.
- Implementing more detailed delivery-status tracking.
- Extending monitoring and recovery capabilities.
- Improving logging and observability.

---

## 16. Conclusion

VIGHT demonstrates how a real-time messaging application depends on multiple networking technologies working together.

By combining React, Rust, MongoDB, Nginx, Docker, WebSockets, and TLS, we built a messaging platform that supports authenticated communication and persistent message storage.

We then extended the project with network segmentation, firewall controls, monitoring scripts, automated recovery, and packet analysis.

Our experiments showed that simulated network delay and packet loss can significantly affect message delivery latency. Wireshark also allowed us to inspect TCP communication and identify a suspected retransmission.

The biggest lesson from this project was understanding that building a working application is only one part of the process. Knowing how data travels, how connections are protected, and how the system behaves when network conditions change is equally important.

VIGHT brought those concepts together in one practical project.

---

## 17. Repository

**GitHub:** [VIGHT Messaging Platform](https://github.com/Pbaaroma/vight_messaging_platform)

**Latest verified implementation commit:** `1a59130`

---

## 18. Project Status

**Status: Academic development and testing completed for the documented implementation.**

The latest verified system health check passed, and the networking, security, monitoring, and performance-testing changes were committed and pushed to the `main` branch.

---

## 19. SDN/NFV Integration

### 19.1 Extension Overview

The final extension introduces Software-Defined Networking (SDN)
and Network Function Virtualization (NFV) into the existing VIGHT
messaging platform without rebuilding the original application.

The React frontend, Rust backend, MongoDB database, Nginx reverse
proxy, authentication system, and WebSocket communication remain
part of the original implementation.

### 19.2 Updated Network Architecture

```text
                 Ryu SDN Controller
                  OpenFlow 1.3
                       |
                       v
Client A -------- Open vSwitch -------- Client B
172.25.10.3          br-sdn             172.25.10.4
                       |
                       v
                Virtual Router
                172.25.10.2
                NFV Firewall
                Rate Limiting
                       |
                       v
                 API Network
                172.25.20.0/24
                       |
                       v
                Rust API Server
                172.25.20.2:8000
                       |
                       v
                 Database Network
                 172.25.30.0/24
                       |
                       v
                    MongoDB
                172.25.30.2
```

The original HTTPS frontend remains available through Nginx.
The SDN experiment uses a separate routed HTTP/WebSocket path
to demonstrate application traffic through Open vSwitch and
the virtualized firewall.

### 19.3 SDN Implementation

Open vSwitch provides the programmable forwarding infrastructure,
while Ryu manages forwarding policies through OpenFlow 1.3.

Implemented capabilities include:

- Dynamic IPv4 source-based traffic blocking.
- REST-based controller communication.
- Selective client access control.
- Dynamic removal of blocking rules.
- OpenFlow flow-table inspection.
- Forwarding through the SDN-controlled network.

Blocking Client B prevented its backend connection while Client A
remained operational. Removing the blocking rule restored access.

### 19.4 NFV Implementation

The existing Docker-based virtual router was extended with
a virtualized rate-limiting network function using iptables.

The policy limits new TCP connections to the Rust API:

- Rate: 5 connections per second.
- Burst allowance: 10 connections.
- Classification: Per source IP address.
- Destination: 172.25.20.2:8000.

During the initial 40-connection burst experiment, 10 connections
succeeded and 30 were rejected.

A subsequent experiment allowed 9 connections and rejected 31.

Client A remained operational during both experiments while
Client B generated excessive connections.

### 19.5 Experimental Results

| Metric | Original VIGHT | SDN/NFV Enabled |
|---|---:|---:|
| Average ping RTT | 0.167 ms | 0.192 ms |
| Ping packet loss | 0% | 0% |
| Average TCP connection time | 0.268 ms | 0.481 ms |
| Average HTTP response time | 0.585 ms | 1.024 ms |
| Average message delivery latency | 5.963 ms | 4.170 ms |
| Successful message deliveries | 10/10 | 10/10 |

The measured application latency was approximately 30.07% lower
during the SDN/NFV experiment.

However, the original and extended message tests use different
communication paths, including differences in TLS and reverse-proxy
processing. Therefore, the improvement cannot be attributed
exclusively to SDN or NFV.

The HTTP response-time experiment measured unauthenticated API
responses, while the message delivery experiment used authenticated
WebSocket sessions.

The ping experiment measured connectivity between the client
and its router rather than the complete application path.

### 19.6 Security and Recovery Results

| Experiment | Result |
|---|---|
| Dynamic client blocking | Passed |
| Dynamic client unblocking | Passed |
| NFV connection rate limiting | Passed |
| Initial excessive connections rejected | 30 out of 40 |
| Initial rejection rate | 75% |
| Repeat experiment connections rejected | 31 out of 40 |
| Repeat experiment rejection rate | 77.5% |
| Unaffected client connectivity | Passed |
| Simulated client container failure | Recovered |
| Recovery script execution time | 8.325 seconds |
| SDN-aware deployment | Passed |
| TCP packet capture | Passed |
| Controller-switch connectivity | Verified |

Packet capture confirmed TCP connection initiation, server
acknowledgment, and connection termination traffic across
interfaces associated with the SDN infrastructure.

The capture recorded 12 packet observations with zero kernel
capture drops. Some packets appeared on multiple interfaces.

### 19.7 Implementation Files

| File | Purpose |
|---|---|
| network/sdn/setup_sdn.sh | Configure Open vSwitch and client interfaces |
| network/sdn/teardown_sdn.sh | Restore original network topology |
| network/sdn/vight_blocker.py | Ryu controller and dynamic blocking |
| network/sdn/Dockerfile.ryu | Containerized Ryu controller |
| network/firewall/ratelimit_rules.sh | Virtualized rate-limiting policy |
| security/tests/block_test.sh | Validate SDN blocking and unblocking |
| security/tests/ratelimit_test.sh | Validate NFV enforcement |
| monitoring/scripts/measure_latency.py | Original and SDN message latency testing |
| automation/deploy.sh | SDN-aware network deployment |
| automation/recovery.sh | SDN-aware failure recovery |

### 19.8 Reproducing the SDN/NFV Extension

The following instructions assume that the original VIGHT
containers are already configured and running on a Linux host
with Docker, Open vSwitch, and ovs-docker installed.

Build the Ryu controller image:

```bash
docker build -f network/sdn/Dockerfile.ryu -t vight-ryu:1.0 .
```

Create the controller container only if it does not already exist:

```bash
docker run -d --name vight-ryu --network host vight-ryu:1.0
```

If the existing controller container is stopped, start it:

```bash
docker start vight-ryu
```

Configure the SDN infrastructure and deploy the network policies:

```bash
sudo ./network/sdn/setup_sdn.sh
sudo ./automation/deploy.sh
```

Verify the controller and forwarding infrastructure:

```bash
sudo ovs-vsctl show
sudo ovs-ofctl -O OpenFlow13 dump-flows br-sdn
curl http://127.0.0.1:8080/blocklist
```

Run the security experiments:

```bash
./security/tests/block_test.sh
./security/tests/ratelimit_test.sh
```

Run the application latency experiment using two existing test
accounts:

```bash
sudo python3 monitoring/scripts/measure_latency.py
```

Select the original or SDN/NFV testing mode when prompted.

The latency script requires Python 3.12 or later with a compatible
websockets dependency available to the executing interpreter.

Execute the recovery procedure:

```bash
sudo ./automation/recovery.sh
```

### 19.9 Automated Deployment and Recovery

The existing deployment and recovery scripts were extended to
detect the presence of the SDN bridge and preserve the correct
network topology.

The recovery procedure restores stopped containers, repairs
missing SDN interfaces, restores routing and firewall policies
when required, and reapplies NFV rate limiting.

A simulated Client A container failure was successfully recovered
with a recovery script execution time of approximately 8.325 seconds.

The deployment procedure also preserves existing Open vSwitch
attachments instead of reconnecting SDN clients to the original
Docker client network.

### 19.10 Challenges and Solutions

Several challenges were encountered during the integration:

- Compatibility issues between Ryu and Python dependencies.
- IP address conflicts between Docker and Open vSwitch.
- Missing SDN interfaces following container restarts.
- Firewall rules being reset during network deployment.
- Ensuring that latency measurements used the actual SDN path.

These challenges were addressed through containerized controller
deployment, conditional network configuration, stale-interface
recovery, NFV policy restoration, and network namespace-based
application testing.

### 19.11 Current Limitations

- The SDN/NFV extension was tested in a controlled local environment.
- A completely fresh installation has not been validated.
- Deployment mode detection depends on the existing SDN bridge.
- Recovery was tested against a client container failure.
- SDN-specific recovery was manually initiated during testing.
- Controller blocking policies are maintained in memory.
- Internal SDN test traffic does not use TLS.
- Performance measurements are based on small experimental samples.
- The Ryu container uses legacy software dependencies.
- Deployment and recovery enable NFV rate limiting by default.
- Additional testing is required before production deployment.

### 19.12 Final Extension Status

The SDN/NFV extension successfully demonstrates programmable
forwarding, virtualized network security functions, authenticated
message delivery, network performance measurement, selective
traffic control, and automated recovery.

The original VIGHT application remains operational while the
extended infrastructure provides additional network control
and security capabilities.

This extension demonstrates how SDN and NFV can be integrated
into an existing application without replacing its core
architecture or functionality.

Further work is required before production deployment.
