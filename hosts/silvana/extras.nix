{ pkgs, ... }:

{

	# -------- DESKTOP ENVIRONMENT --------
	imports = [
		../../modules/sddm-astronaut.nix # Import SDDM with Astronaut theme
		../../modules/sleek-grub-theme.nix # Import GRUB theme
		../../modules/hyprland.nix # Enable Hyprland WM
		../../modules/fonts.nix # Add default fonts
		../../modules/neovim.nix # Enable Neovim
		../../modules/mpd.nix # Enable Music Player Daemon
		./vfio-config.nix # VFIO stuff
	];

	# - GNOME -
	# services.xserver.enable = true;
	# services.desktopManager.gnome.enable = true;
	# Disable certain preinstalled software
	# services.gnome.games.enable = false;
	# services.gnome.core-developer-tools.enable = false;
	services.gnome.gcr-ssh-agent.enable = false;

	# - Cosmic -
	# services.desktopManager.cosmic = {
	# 	enable = true;
	# 	xwayland.enable	= true;
	# };
	# services.system76-scheduler.enable = true;

	services.xserver = {
		desktopManager.cinnamon.enable = true;
	};

	# - Install Thunar -
	programs.thunar.enable = true;
	programs.thunar.plugins = with pkgs; [ thunar-archive-plugin thunar-volman thunar-media-tags-plugin ];

	# -------- GAMES --------

	# - STEAM -
	programs.steam = {
		enable = true;
		remotePlay.openFirewall = true; # Open ports in the firewall for Steam Remote Play
		dedicatedServer.openFirewall = true; # Open ports in the firewall for Source Dedicated Server
	};

	# -------- UTILITIES --------
	services.gvfs.enable = true; # Mount, trash, and other functionalities
	services.tumbler.enable = true; # Thumbnail support for images

	# - Ollama LLM setup -
	services.ollama = {
		enable = true;
		package = pkgs.unstable.ollama-vulkan;
	};
	services.open-webui = {
		enable = true;
		package = pkgs.unstable.open-webui;
		port = 3000;
		host = "0.0.0.0";
	};

	# - Tailscale -
	services.tailscale = {
		enable = true;
		useRoutingFeatures = "both";
	};

	# - Jellyfin -
	services.jellyfin = {
		enable = true;
		openFirewall = true;
		user = "arik";
	};

	# - Immich -
	services.immich = {
		enable = true;
		port = 2283;
		accelerationDevices = null;
		openFirewall = true;
		host = "0.0.0.0";
		# mediaLocation = "/home/immich/";
		# environment = {
		# 	IMMICH_IGNORE_MOUNT_CHECK_ERRORS = "true";
		# };
	};
		

	services.flatpak.enable = true; # Enable Flatpak.


	# - k3b CD Burner -
	security.wrappers = {
		cdrdao = {
			setuid = true;
			owner = "root";
			group = "cdrom";
			permissions = "u+wrx,g+x";
			source = "${pkgs.cdrdao}/bin/cdrdao";
		};
		cdrecord = {
			setuid = true;
			owner = "root";
			group = "cdrom";
			permissions = "u+wrx,g+x";
			source = "${pkgs.cdrtools}/bin/cdrecord";
		};
	};

	# -------- SYNCTHING --------
	services.syncthing = {
		enable = true;
		group = "users";
		user = "arik";
		dataDir = "/home/arik/Sync/default";
		configDir = "/home/arik/.config/syncthing";
	};

	# Syncthing ports: 8384 for remote access to GUI
	# 22000 TCP and/or UDP for sync traffic
	# 21027/UDP for discovery
	# source: https://docs.syncthing.net/users/firewall.html
	networking.firewall.allowedTCPPorts = [ 8384 22000 ];
	networking.firewall.allowedUDPPorts = [ 22000 21027 ];

	# -------- HARDWARE --------
	# - Setup Bootloader -
	boot.loader = {
		efi = {
			canTouchEfiVariables = true; # Whether the installation process is allowed to modify EFI boot variables.
		};
		grub = { # Enable GRUB as bootloader.
			enable = true;
			efiSupport = true;
			device = "nodev";
			useOSProber = true;
		};
	};

	fileSystems = {
		"/home" = { # Home partition - nvme1n1p1
			device = "/dev/disk/by-uuid/bdee067f-4213-4889-b0c8-f69d4f5f3e7f";
			fsType = "ext4";
			options = ["defaults"]; # Mount options (optional). NOTE: Use square brackets around string.
		};
		"/mnt/pool" = { # Mount MergerFS filesystem.
			device = "/mnt/drives/drive*";
			fsType = "fuse.mergerfs";
			options = ["cache.files=partial" "dropcacheonclose=true" "category.create=mfs"];
		};
		"/mnt/c" = { # Mount 1TB SSD drive.
		device = "/dev/disk/by-uuid/a030f9c6-c4e4-49e9-a18c-4769e3f3e8ac";
		fsType = "ext4";
		options = ["defaults"];
		};
		"/mnt/immich" = {
			device = "/home/arik/Pictures";
			depends = [
				"/home"
			];
			fsType = "none";
			options = [
				"bind"
			];
		};
		# - MergerFS and SnapRAID drive mounts -
		"/mnt/drives/drive1" = { # Mount 8TB drive.
			device = "/dev/disk/by-label/pool1_drive1";
			fsType = "ext4";
			options = ["defaults"];
		};
		"/mnt/drives/drive2" = { # Mount 1TB HDD drive.
			device = "/dev/disk/by-label/pool1_drive2";
			fsType = "ext4";
			options = ["defaults"];
		};
		"mnt/drives/parity1" = { # Mount 8TB parity drive.
			device = "/dev/disk/by-label/pool1_parity1";
			fsType = "ext4";
			options = ["defaults"];
		};
	};

	services.snapraid = {
		enable = true;
		dataDisks = {
			d1 = "/mnt/drives/drive1";
			d2 = "/mnt/drives/drive2";
		};
		contentFiles = [
			"/var/snapraid.content"
			"/mnt/drives/drive1/.snapraid.content"
			"/mnt/drives/drive2/.snapraid.content"
			"/mnt/drives/parity1/.snapraid.content"
		];
		parityFiles = [
			"/mnt/drives/parity1/snapraid.parity"
		];
		sync.interval = "daily";
		scrub.interval = "weekly";
	};

	# Enable Software RAID (DO NOT REMOVE!!!)
	# boot.swraid = {
	# 	enable = true;
	# 	mdadmConf = "MAILADDR nobody@nowhere";
	# };

	# - Enable Swap File -
	swapDevices = [ {
		device = "/var/lib/swapfile";
		size = 32*1024;
	} ];

	# - Graphics Support -
	hardware.amdgpu.opencl.enable = true; # Enable OpenCL support
	
	# - Add SCSi Generic driver for reading DVD players -
	boot.kernelModules = [ "sg" ];

	# - Audio -
	security.rtkit.enable = true;
	services.pipewire = {
		enable = true;
		alsa.enable = true;
		alsa.support32Bit = true;
		pulse.enable = true;
		# If you want to use JACK applications, uncomment this
		#jack.enable = true;
	};

	# - Enable Bluetooth -
	hardware.bluetooth.enable = true; # enables support for Bluetooth
	hardware.bluetooth.powerOnBoot = true; # powers up the default Bluetooth controller on boot

	# - Printing -
	services.printing.enable = true; # Enable CUPS to print documents.
	services.printing.drivers = with pkgs; [ # Printer packages to include:
		gutenprint
		hplip
		splix
	];
	services.avahi = {
		enable = true;
		nssmdns4 = true;
		openFirewall = true;
	};

	# - RGB -
	# ckb-next
	# hardware.ckb-next.enable = true; # Enable ckb-next daemon.
	# OpenRGB
	services.hardware.openrgb.enable = true; # Enable OpenRGB daemon and other options.
	# services.hardware.openrgb.motherboard = "amd"; # Ensure it's using AMD modules (should be automatically though).

	# - OpenTabletDriver -
	hardware.opentabletdriver.enable = true; # Enable OpenTabletDriver.

	# - APC UPS Daemon -
	services.apcupsd.enable = true;



	# -------- PACKAGES --------
	environment.systemPackages = (with pkgs; [

		# Install syncthing
		syncthing

		# Install bluetooth manager GUI
		blueman

		kitty # My default terminal.
		cool-retro-term # An overly-fancy terminal emulator.

		firefox
		keepassxc # KeePassXC password manager.
		keepass-diff # Diff databases.
		kpcli # KeePass CLI utility.

		# GPU utilities
		radeontop # AMDGPU utilization tool.
		amdgpu_top # AMD GPU CLI monitoring tool.
		lact # AMDGPU GUI software. *****
		vulkan-tools # Utils for Vulkan

		# Fun terminal utils
		feh # A light-weight image viewer.
		figlet # Generate ASCII word art.
		gallery-dl # Download images galleries from image hosting sites.
		ytfzf # Find, download, and watch Youtube videos from the terminal.
		glow # Utility for rendering Markdown in the terminal.
		fastfetch # System info fetcher and snowflake displayer.
		spotdl # Spotify music downloader.
		id3v2 # Music metadata viewing and editing tool.

		# GUI Desktop Utils
		baobab # Like WinDirStat. GTK graphical file usage viewer.
		font-manager # Font viewing app.
		gucharmap # GNOME character map viewer.
		gnome-calculator # GNOME's default calculator app.
		galculator # GTK Calculator.
		kdiff3 # Diff and merge up to 3 files or directories at once.
		meld # GTK diff and merge tool.
		remmina # Remote desktop client.

		# GUI Productivity Software
		chromium
		obsidian # Personal note-taking and thought organizing app.
		# calibre # E-reader
	    # evince # All-purpose document viewer (PDFs, etc.).
	    zathura # another all purpose doc viewer. check Nix options for it.
		hugo # Static website generator.
		pandoc # General filetype converter (eg. md to html).
		libreoffice # LibreOffice
		teams-for-linux # Microsoft Teams
		zoom-us # Video call software
		# hydrus # Image tagging and organizing software for desktop

		# TEXT EDITORS
		vim # Do not forget to add an editor to edit configuration.nix! The Nano editor is also installed by default.
		zed-editor # New IDE trying to replace vscodium.
		vscodium # Yeahhh I'm adding it back
		mousepad # basic text editor from XFCE.

		# CREATIVE TOOLS
		audacity # Audio editing suite.
		lmms # Linux music production software.
		# openutau # Open-source UTAU alternative.
		# libsForQt5.kdenlive # KDE's video editor.
		# ft2-clone # Fasttracker II clone.
		# furnace # Chiptune tracker.
		# goattracker # Commodore 64 tracker.
		# klystrack # C64/Amiga/NES tracker.
		# blender-hip # HIP/ROCm version of Blender?
		blender # 3D Modeling software.
		gimp3 # Raster editing program.
		inkscape # Vector illustration program.
		krita # Photo editing and painting program.
		# calf # Open source audio plugins for musicians.
		# easyeffects # PipeWire audio effects.
		# davinci-resolve # Video editing program.
		# davinci-resolve-studio # Paid version of DaVinci. Doesn't include H264/265 support, convert with ffmpeg. https://wiki.nixos.org/wiki/DaVinci_Resolve#Cannot_import_video_file
		ffmpeg # Audio and video tool.
		ffmpegthumbnailer # Generates thumbnails of images and video for file browsers, etc.
		# helvum # GTK Patchbay for PipeWire.
		mpv # Media player.
		rmpc # TUI Music Player
		makemkv # DVD ripping software.
		mkvtoolnix # Tools for combining mkv files and stuff.
		handbrake # Tool for converting video files and ripping DVDs
		# obs-studio # Video recording software.
		# strawberry # Music player app.
		# cura # Slicer for 3D printing.
		freecad-wayland # Open-source CAD software.
		# openscad # Programmatic CAD software.
		# love # Love2D, a 2D game engine that used Lua scripting.
		libresprite # Pixel art software, FOSS fork of aseprite.
		blockbench # 3D modeling software (for Minecraft mainly)

		# SOCIAL
		vesktop # Modded discord desktop client.

		# GAMES
		prismlauncher # Minecraft instance manager.
		packwiz # Minecraft modpack/instance CLI manager with Git integration.
		mangohud # Game stat overlay software.
		# mindustry-wayland # Mindustry game
		# heroic # Heroic game launcher
		# itch # itch.io launcher

		# MUSIC
		spotify


		# UNSORTED
		cdrtools # CD, DVD, and Blu-Ray burning tools.
		libisoburn # CD burning tool.
		# mtools # Utilities to access MS-DOS disks.
		# ntfs3g # NTFS filesystem driver.
		usbutils # Tools for working with USB devices, such as lsusb.
		smartmontools # Hard drive health monitoring tools.
		libimobiledevice # iPhone utilities
		ifuse
		exfatprogs # exFAT filesystem utilities.
		foomatic-db-engine # A big set of utilities for printing.
		ghostscript # Postscript interpreter for PDFs and stuff.
		jdk # Java 19, main release of Java on NixOS. May include other Java versions too?
		gvfs # Virtual Filesystem support library
		easytag # GUI ID3 song metadata viewer and editor.
		eyed3 # Terminal song metadata editor.
		kdePackages.k3b # for k3b CD Burner.
		jellyfin
		jellyfin-web
		jellyfin-ffmpeg
		sniffnet # Easy GUI net traffic analyzer.
		virtualbox
		android-tools # Android ADB SDK and Fastboot.

		# --- CRITICAL SYSTEM UTILITIES ---
		mergerfs # Merged drive/directory userspace filesystem utility. IMPORTANT: In use for my "fake RAID" array.


		# --- GNOME EXTENSIONS ---

	])

	++

	(with pkgs.unstable; [

		yt-dlp # Youtube/video downloader, youtube-dl fork.

	]);

}
