# MoonBit RadioFrame (`moonbit-radioframe`)

> **MoonBit 无线通信帧与链路仿真工具包**
> A modular, high-performance MoonBit toolkit for low-power wireless frame encoding/decoding (IEEE 802.15.4 specifications), bit-level packing, MAC address filtering, FCS checksum verification, in-memory channel impairment simulation, CSMA/CA backoff, radio energy tracking, standard 10-round AES-128 block cipher, IEEE 802.15.4 / RFC 3610 standard AES-CCM* authenticated encryption, RPL IPv6 mesh routing, DSSS modulation, and Wireshark PCAP/PCAPNG binary exporters.

---

## 📖 Overview

`moonbit-radioframe` provides an end-to-end framework for modeling, encoding, analyzing, and simulating low-power wireless communication protocols in pure MoonBit. 

Designed without hard dependencies on physical microcontrollers or hardware drivers, `moonbit-radioframe` serves as an experimental, educational, and testing infrastructure for MoonBit IoT protocols, wireless networking research, and Link-layer simulation.

---

## 🌟 Key Features

1. **Bitstream Engine (`src/bitstream`)**:
   - High-throughput `BitReader` and `BitWriter` supporting MSB-first and LSB-first bit orders.
   - Arbitrary bit-width integer field packing (1-64 bits) and non-byte-aligned slice operations.
   - Precise bit position manipulation, boundary checks, and alignment flushing.

2. **Multi-Protocol Wireless Frame Codecs (`src/frame`)**:
   - IEEE 802.15.4 16-bit Frame Control Field (FCF) parser and builder (Beacon, Data, ACK, MAC Cmd).
   - Addressing mode codecs (None, 16-bit Short, 64-bit Extended, 0xFFFF Broadcast).
   - PAN ID compression logic, auxiliary security header serialization, and frame structure validators.
   - BLE Advertising PDU codec (ADV_IND, ADV_DIRECT_IND, SCAN_REQ, SCAN_RSP, CONNECT_IND).
   - LoRaWAN MHDR & Data frame codecs.
   - Zigbee NWK layer header codec.

3. **Integrity & Diagnostics (`src/integrity`)**:
   - IEEE 802.15.4 16-bit FCS CRC16-CCITT calculation.
   - CRC32 checksum engine for extended frame headers.
   - RFC 1071 16-bit Internet checksum & XOR parity checksums.
   - Automated frame corruption diagnostics and bit-flip / burst error injectors.

4. **MAC Filtering & Protocol Layer (`src/filter`, `src/mac`)**:
   - Promiscuous mode, local PAN ID validation, short/extended destination filtering, and broadcast handling.
   - Slotted/Unslotted CSMA/CA backoff simulator with dynamic exponent scaling.
   - Sequence-tracked ACK generation, timeout manager, and retransmission stats collector.
   - Superframe BO/SO timing spec calculator and Guaranteed Time Slot (GTS) allocator.
   - 802.15.4 MAC Command payloads (Association Request/Response, Disassociation, Beacon Request).

5. **Channel Impairment & Wave Simulator (`src/channel`, `src/phy`)**:
   - In-memory link simulator with configurable packet loss rate (PPM), latency distribution, jitter, duplication, and temporal collision detection windows.
   - Rayleigh multipath fading attenuation model and AWGN thermal noise / BER curve calculator.
   - DSSS (Direct Sequence Spread Spectrum) 32-chip PN sequence spreading and despreading engine.
   - 2.4GHz ISM Band channel frequency calculator (Channels 11-26).
   - Link budget calculator (EIRP, Noise Floor, Link Margin in dB).

6. **Network Graph & Mesh Routing (`src/topology`, `src/mesh`)**:
   - 3D spatial node positioning (`Position3D`) and link distance calculation.
   - Friis Free-Space and Log-Distance Path Loss models.
   - Received Signal Strength Indicator (RSSI dBm) and Link Quality Indicator (LQI 0-255) calculators.
   - AODV-Jr routing table with sequence number and expiration handling.
   - RPL (IPv6 Routing Protocol for Low-Power and Lossy Networks) DIO / DAO messages and DODAG rank calculator with MRHOF ETX estimator.

7. **Standard AES-128 & IEEE 802.15.4 AES-CCM* Security (`src/security`)**:
   - Standard 10-round 128-bit AES block cipher implementation (`SubBytes`, `ShiftRows`, `MixColumns`, `AddRoundKey`, key expansion).
   - IEEE 802.15.4 / RFC 3610 standard-compliant AES-CCM* authenticated encryption and decryption engine.
   - AES128-CBC-MAC authentication tag calculation (MIC-32, MIC-64, MIC-128) and CTR mode stream encryption.
   - Frame Counter anti-replay protection window.

8. **Radio Energy Model (`src/energy`)**:
   - Low-power radio energy state machine (Sleep, Idle/Listen, TX, RX, CCA).
   - Charge (mAh), energy (Joules), and estimated battery life model (e.g. for CC2530 transceivers).

9. **Visualization & Wireshark PCAP Exporters (`src/visualization`, `src/cli`, `cmd/main`)**:
   - ASCII 2D node map topology renderer.
   - Wireshark binary PCAP (Link type 195) and PCAP-NG (Section Header Block & Enhanced Packet Block) exporters.
   - Hexadecimal frame parsing, batch trace analyzer, summary formatting, and CLI simulation reporter.

---

## 🏗️ Architecture

```mermaid
graph TD
    SubApp[cmd/main Executable CLI] --> CLI[src/cli Toolkit]
    CLI --> Frame[src/frame Multi-Protocol Codecs]
    CLI --> Channel[src/channel Link Simulator]
    CLI --> Vis[src/visualization ASCII & PCAP/PCAPNG]
    
    Channel --> Integrity[src/integrity FCS & CRC]
    Channel --> Filter[src/filter MAC Filter]
    Channel --> Phy[src/phy DSSS & Link Budget]

    MAC[src/mac CSMA/CA & Superframe] --> Frame
    Topology[src/topology RSSI & Path Loss] --> Channel
    Mesh[src/mesh RPL & AODV Routing] --> Topology

    Security[src/security AES-128 & AES-CCM*] --> Frame
    Frame --> Bitstream[src/bitstream BitReader/BitWriter]
    Integrity --> Bitstream
```

---

## 🛠️ Package Layout

| Package Path | Description |
| :--- | :--- |
| [`src/bitstream`](file:///d:/%E6%9D%8E%E6%AC%A3%E6%80%A1%E5%88%9D%E5%AE%A12/src/bitstream) | Bit-level stream reader, writer, alignment & endianness helpers |
| [`src/integrity`](file:///d:/%E6%9D%8E%E6%AC%A3%E6%80%A1%E5%88%9D%E5%AE%A12/src/integrity) | CRC16-CCITT, CRC32, checksums and error diagnostic tools |
| [`src/frame`](file:///d:/%E6%9D%8E%E6%AC%A3%E6%80%A1%E5%88%9D%E5%AE%A12/src/frame) | IEEE 802.15.4 / BLE / LoRaWAN / Zigbee frame structures, FCF, and codecs |
| [`src/filter`](file:///d:/%E6%9D%8E%E6%AC%A3%E6%80%A1%E5%88%9D%E5%AE%A12/src/filter) | Destination MAC address and PAN ID filter engine |
| [`src/mac`](file:///d:/%E6%9D%8E%E6%AC%A3%E6%80%A1%E5%88%9D%E5%AE%A12/src/mac) | CSMA/CA backoff simulator, ACK manager, superframe GTS, and MAC commands |
| [`src/channel`](file:///d:/%E6%9D%8E%E6%AC%A3%E6%80%A1%E5%88%9D%E5%AE%A12/src/channel) | In-memory channel model for loss, delay, jitter, Rayleigh fading, AWGN noise |
| [`src/topology`](file:///d:/%E6%9D%8E%E6%AC%A3%E6%80%A1%E5%88%9D%E5%AE%A12/src/topology) | 3D Node graph, Friis path loss model, RSSI & LQI calculators, AODV routing |
| [`src/phy`](file:///d:/%E6%9D%8E%E6%AC%A3%E6%80%A1%E5%88%9D%E5%AE%A12/src/phy) | DSSS 32-chip PN modulation, 2.4GHz ISM channels, and link budget calculator |
| [`src/mesh`](file:///d:/%E6%9D%8E%E6%AC%A3%E6%80%A1%E5%88%9D%E5%AE%A12/src/mesh) | RPL IPv6 mesh routing (DIO/DAO, DODAG rank, MRHOF ETX estimator) |
| [`src/security`](file:///d:/%E6%9D%8E%E6%AC%A3%E6%80%A1%E5%88%9D%E5%AE%A12/src/security) | Standard AES-128 block cipher, IEEE 802.15.4 AES-CCM* (CBC-MAC + CTR), replay window |
| [`src/visualization`](file:///d:/%E6%9D%8E%E6%AC%A3%E6%80%A1%E5%88%9D%E5%AE%A12/src/visualization) | ASCII 2D topology map grid renderer, Wireshark PCAP & PCAPNG binary exporters |
| [`src/energy`](file:///d:/%E6%9D%8E%E6%AC%A3%E6%80%A1%E5%88%9D%E5%AE%A12/src/energy) | Low-power radio energy state machine and battery estimation |
| [`src/cli`](file:///d:/%E6%9D%8E%E6%AC%A3%E6%80%A1%E5%88%9D%E5%AE%A12/src/cli) | Hex codec, frame summary formatter, batch analyzer, and CLI simulation reporter |
| [`cmd/main`](file:///d:/%E6%9D%8E%E6%AC%A3%E6%80%A1%E5%88%9D%E5%AE%A12/cmd/main) | Main CLI application entry point |
| [`test`](file:///d:/%E6%9D%8E%E6%AC%A3%E6%80%A1%E5%88%9D%E5%AE%A12/test) | End-to-end integration and benchmark test suite |

---

## ⚡ Quick Start & Examples

### 1. IEEE 802.15.4 AES-CCM* Authenticated Encryption

```moonbit
let key = Bytes::from_array([
  (0xC0).to_byte(), (0xC1).to_byte(), (0xC2).to_byte(), (0xC3).to_byte(),
  (0xC4).to_byte(), (0xC5).to_byte(), (0xC6).to_byte(), (0xC7).to_byte(),
  (0xC8).to_byte(), (0xC9).to_byte(), (0xCA).to_byte(), (0xCB).to_byte(),
  (0xCC).to_byte(), (0xCD).to_byte(), (0xCE).to_byte(), (0xCF).to_byte()
])
let nonce = Bytes::from_array(Array::make(13, (0x01).to_byte()))
let header = Bytes::from_array([(0x01).to_byte(), (0x02).to_byte()])
let payload = Bytes::from_array([(0x48).to_byte(), (0x65).to_byte(), (0x6C).to_byte(), (0x6C).to_byte(), (0x6F).to_byte()])

// Authenticated Encryption using AES-128 CBC-MAC (MIC32) + CTR Encryption
let (ciphertext, mic_tag) = @security.aes_ccm_star_encrypt(key, nonce, header, payload, EncMic32)

// Decryption and MIC Authentication Tag Verification
let decrypted = @security.aes_ccm_star_decrypt(key, nonce, header, ciphertext, mic_tag, EncMic32).unwrap()
```

### 2. Encode & Decode IEEE 802.15.4 MAC Frame

```moonbit
let fcf = @frame.FrameControlField::new(
  frame_type=Data,
  ack_request=true,
  pan_id_compression=true,
  dest_addr_mode=Short16,
  src_addr_mode=Short16,
)
let header : @frame.MacFrameHeader = {
  fcf,
  seq_num: 42,
  dest_pan_id: Some(0x1234U),
  dest_addr: @frame.MacAddress::ShortAddress(0x0001U),
  src_pan_id: Some(0x1234U),
  src_addr: @frame.MacAddress::ShortAddress(0x0002U),
  aux_sec: None,
}
let payload = Bytes::from_array([ (0x48).to_byte(), (0x69).to_byte() ])
let frame = @frame.MacFrame::new(header, payload)

// Serialize to byte array with FCS checksum
let encoded_bytes = @frame.encode_mac_frame(frame).unwrap()

// Deserialize back to structured MAC frame
let decoded_frame = @frame.decode_mac_frame(encoded_bytes).unwrap()
```

### 3. Run Executable CLI Demo

```bash
moon run cmd/main
```

---

## 🧪 Verification & Building

Run all strict checks and test suites:

```bash
# Format MoonBit source code
moon fmt

# Regenerate package interfaces (.mbti)
moon info

# Run strict type checking and linting
moon check --deny-warn

# Execute unit and integration tests
moon test
```

---

## 📄 License

Distributed under the **Apache-2.0** License. See [`LICENSE`](file:///d:/%E6%9D%8E%E6%AC%A3%E6%80%A1%E5%88%9D%E5%AE%A12/LICENSE) for details.
