{ config, pkgs, ... }:

{
  # Aktivera libvirtd-demonen som sköter de virtuella maskinerna
  virtualisation.libvirtd = {
    enable = true;
    # Aktiverar TPM (behövs t.ex. om du vill testa Windows 11 i framtiden)
    qemu.ovmf.enable = true;
  };

  # Aktivera Virt-manager (det grafiska gränssnittet)
  programs.virt-manager.enable = true;

  # Aktivera Spice-delning så att du kan dela urklipp (copy-paste) 
  # och automatiskt ändra skärmupplösning mellan din laptop och VM:en
  services.spice-vdagentd.enable = true;

  # Extra paket som underlättar hantering av virtuella diskar och nätverk
  environment.systemPackages = with pkgs; [
    spice-gtk       # Protokoll för grafik/ljud till VM-fönstret
    bridge-utils    # För avancerad nätverkshantering om du vill brygga nätverket
  ];

  # OBS: Kom ihåg att lägga till din användare i "libvirtd"-gruppen 
  # i din vanliga användarkonfiguration, eller lägg till denna rad:
  # users.users.DITT_ANVÄNDARNAMN.extraGroups = [ "libvirtd" ];
}
