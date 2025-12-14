# 🎮 SNES ROM Reader

A Super Nintendo Entertainment System (SNES) ROM header parser written in Gleam. This tool reads and extracts metadata from SNES ROM files, automatically detecting the ROM type (LoROM/HiROM) and handling both headered and non-headered ROM formats.

## 📋 Overview

The SNES ROM Reader is a command-line utility that analyzes SNES ROM files and extracts important information from their internal headers. It supports multiple ROM formats and automatically tries different memory mapping configurations to find the correct header location.

### What is a SNES ROM Header?

SNES cartridges contain an internal header with metadata about the game, including:

- Game title (21 characters)
- Region code (Japan, USA/North America, Europe, etc.)
- ROM size and type
- Memory mapping mode (LoROM or HiROM)
- SRAM configuration

This information is stored at specific memory offsets depending on the ROM's memory mapping configuration.

## ✨ Features

- **Automatic ROM Type Detection**: Identifies LoROM and HiROM configurations automatically
- **Header Detection**: Tries multiple standard offsets (0x7FC0, 0x81C0, 0xFFC0, 0x101C0)
- **Headered ROM Support**: Handles ROMs with 512-byte copier headers
- **UTF-8 Safe**: Gracefully handles invalid characters in game titles
- **Name Cleaning**: Removes null bytes and trims whitespace from game names
- **Region Detection**: Identifies game regions (Japan, USA/North America, Europe, Other)
- **Robust Error Handling**: Validates headers and reports errors for invalid ROMs

## 🚀 Installation

### Prerequisites

- [Gleam](https://gleam.run/) (latest version)
- Erlang/OTP 26 or later

### Building from Source

```sh
# Clone the repository
git clone https://github.com/Shobon03/snes_reader.git
cd snes_reader

# Build the project
gleam build

# Run tests
gleam test
```

## 📖 Usage

### Command Line

```sh
# Run with a ROM file
gleam run -- path/to/your/rom.sfc

# Example with Super Mario World
gleam run -- ~/roms/super_mario_world.smc
```

### Example Output

```
Reading ROM from file: /home/user/roms/super_mario_world.smc
File type: smc
Searching for header at multiple addresses...
--- SNES ROM INFO ---
Offset Found: 0x7FC0
Name: SUPER MARIO WORLD
Region: USA / North America
```

## 🔧 How It Works

### ROM Memory Mapping

SNES ROMs use two main memory mapping modes:

1. **LoROM**: Smaller games (up to 4MB), header at offset 0x7FC0
2. **HiROM**: Larger games, header at offset 0xFFC0

Some ROMs also include a 512-byte copier header, which shifts these offsets:

- LoROM + Header: 0x81C0
- HiROM + Header: 0x101C0

### Detection Algorithm

The parser uses a recursive algorithm that:

1. Attempts to read the header at the first offset (0x7FC0 - LoROM)
2. Validates the header structure and data
3. If invalid, tries the next offset (0x81C0 - LoROM with copier header)
4. Continues through all possible offsets until a valid header is found
5. Returns an error if no valid header is detected

### Header Structure

The SNES header is 64 bytes and contains:

| Offset | Size | Description        |
| ------ | ---- | ------------------ |
| 0x00   | 21   | Game Title         |
| 0x15   | 1    | Map Mode           |
| 0x16   | 1    | ROM Type           |
| 0x17   | 1    | ROM Size           |
| 0x18   | 1    | SRAM Size          |
| 0x19   | 1    | Region Code        |
| 0x1A   | 1    | Developer ID       |
| 0x1B   | 1    | Version Number     |
| ...    | ...  | Checksums and more |

### Region Codes

| Code | Region              |
| ---- | ------------------- |
| 0    | Japan               |
| 1    | USA / North America |
| 2    | Europe              |
| 3+   | Other/Unknown       |

## 🧪 Testing

The project includes comprehensive tests covering:

- Valid LoROM and HiROM parsing
- Region code detection
- Name cleaning (null bytes, whitespace)
- Invalid ROM handling
- Multi-offset detection
- Edge cases (empty names, invalid data, small files)

Run the test suite:

```sh
gleam test
```

## 📂 Project Structure

```
snes_reader/
├── src/
│   └── snes_reader.gleam    # Main parser implementation
├── test/
│   └── snes_reader_test.gleam  # Comprehensive test suite
├── gleam.toml               # Project configuration
├── README.md                # This file
└── LICENSE                  # MIT License
```

## 🛠️ API Reference

### Types

```gleam
pub type SNESHeader {
  SNESHeader(
    name: String,
    region: Int,
    detected_offset: Int
  )
}

pub type SNESRom {
  SNESRom(
    bits: BitArray,
    filetype: String
  )
}
```

### Public Functions

```gleam
// Main entry point - parses ROM from command line argument
pub fn main() -> Nil

// Finds and parses SNES header from ROM data
// Public for testing purposes
pub fn find_header_recursively(
  rom_data: BitArray,
  offsets: List(Int)
) -> Result(SNESHeader, Nil)
```

## 🤝 Contributing

Contributions are welcome! Here are some ways you can contribute:

- Report bugs and suggest features via GitHub Issues
- Submit pull requests with bug fixes or new features
- Improve documentation
- Add support for more ROM formats
- Enhance error messages

### Development Guidelines

1. Write tests for new features
2. Ensure all tests pass before submitting PRs
3. Follow Gleam coding conventions
4. Update documentation as needed

## 📝 Known Limitations

- Currently only extracts basic header information (name, region, offset)
- Does not validate checksums
- Does not parse extended header information
- Limited to standard SNES ROM formats (no support for unusual cartridge types)

## 🗺️ Roadmap

Future enhancements could include:

- [ ] Checksum validation
- [ ] Extended header parsing (ROM size, SRAM size, etc.)
- [ ] Support for special chip detection (SA-1, SuperFX, etc.)
- [ ] JSON output format option
- [ ] Batch processing of multiple ROMs
- [ ] GUI version

## 📚 Resources

### SNES Development Documentation

- [SNES Development Wiki](https://wiki.superfamicom.org/)
- [Fullsnes Documentation](https://problemkaputt.de/fullsnes.htm)
- [ROM Hacking.net SNES Docs](https://www.romhacking.net/documents/196/)

### Gleam Resources

- [Gleam Language Tour](https://tour.gleam.run/)
- [Gleam Documentation](https://gleam.run/documentation/)
- [Gleam Standard Library](https://hexdocs.pm/gleam_stdlib/)

## 📄 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## 👤 Author

Created by Shobon03 with Gleam for the retro gaming community.

## 🙏 Acknowledgments

- The SNES homebrew and ROM hacking community for documentation
- The Gleam team for creating an excellent language
- All contributors who help improve this project
