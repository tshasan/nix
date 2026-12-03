{ self, ... }:
let
  # Post-quantum hybrids only (Dec 2026 NSA/CISA advisory on X25519/P-256).
  # sntrup761 has been in OpenSSH since 9.0, so any current client connects.
  kexAlgorithms = [
    "mlkem768x25519-sha256"
    "sntrup761x25519-sha512"
    "sntrup761x25519-sha512@openssh.com"
  ];
  # AEAD only: no CTR mode, no separate MAC needed.
  ciphers = [
    "chacha20-poly1305@openssh.com"
    "aes256-gcm@openssh.com"
    "aes128-gcm@openssh.com"
  ];
  # Only used by non-AEAD ciphers, which are disabled; kept strict anyway.
  macs = [
    "hmac-sha2-512-etm@openssh.com"
    "hmac-sha2-256-etm@openssh.com"
  ];
  # ML-DSA-44 hybrid preferred. Plain Ed25519 stays only until every client
  # (forge's callers, the Macs) has an ML-DSA key; then drop the Ed25519 lines.
  keyAlgorithms = [
    "ssh-mldsa44-ed25519"
    "ssh-mldsa44-ed25519-cert"
    "ssh-ed25519"
    "ssh-ed25519-cert-v01@openssh.com"
    "sk-ssh-ed25519@openssh.com"
    "sk-ssh-ed25519-cert-v01@openssh.com"
  ];
in
{
  flake.nixosModules.ssh = _: {
    services.openssh = {
      enable = true;
      hostKeys = [
        {
          path = "/etc/ssh/ssh_host_ed25519_key";
          type = "ed25519";
        }
        {
          path = "/etc/ssh/ssh_host_mldsa44_ed25519_key";
          type = "mldsa44-ed25519";
        }
      ];
      settings = {
        AllowUsers = [ self.lib.user.username ];
        PermitRootLogin = "no";
        PasswordAuthentication = false;
        KbdInteractiveAuthentication = false;
        PubkeyAuthentication = true;
        X11Forwarding = false;
        KexAlgorithms = kexAlgorithms;
        Ciphers = ciphers;
        Macs = macs;
        HostKeyAlgorithms = builtins.concatStringsSep "," keyAlgorithms;
        PubkeyAcceptedAlgorithms = builtins.concatStringsSep "," keyAlgorithms;
      };
    };

    # Outgoing connections: same KEX/cipher policy. Host key algorithms are
    # left at defaults so hosts that only offer RSA/ECDSA (rare, but e.g.
    # some appliances) still work; modern hosts negotiate ed25519/ML-DSA.
    programs.ssh = {
      inherit kexAlgorithms ciphers macs;
    };
  };
}
