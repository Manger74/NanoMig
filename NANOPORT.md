### **Install NanoPort**

Virtual **Zorro II** network card & **SANA II** driver for **PicoW** and **Pico2W** 

1. Flash the **Core** and a FPGA **Companion** firmware with nanoport support.
2. Install **Roadshow**
3. Copy `nanoport.device` to `DEVS:Networks/`.
4. Roadshow: create `DEVS:NetInterfaces/nanoport`:

   ```
   device=DEVS:Networks/nanoport.device
   unit=0
   configure=dhcp
   ```

   For a static address replace `configure=dhcp` with
   `address=192.168.0.50` and `netmask=255.255.255.0` and set the
   default route and the name server as described in the Roadshow
   documentation (`DEVS:Internet/routes`, `DEVS:Internet/name_resolution`).
5. `AddNetInterface nanoport` (or reboot if the interface is in
   `DEVS:NetInterfaces` and Roadshow starts it automatically).

The Companion prints `NET: attached to ...`, `NET: Amiga online` and
`NET: Amiga IP is ...` on its debug console (telnet) once the Amiga
talks to the network.
  
