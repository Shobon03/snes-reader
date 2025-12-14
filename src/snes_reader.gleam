import argv
import gleam/bit_array
import gleam/int
import gleam/io
import gleam/list
import gleam/string
import simplifile

pub type SNESHeader {
  SNESHeader(name: String, region: Int, detected_offset: Int)
}

pub type SNESRom {
  SNESRom(bits: BitArray, filetype: String)
}

// Possible offset list:
// 0x7FC0  = LoROM
// 0x81C0  = LoROM + Header (512 bytes)
// 0xFFC0  = HiROM
// 0x101C0 = HiROM + Header (512 bytes)
const possible_offsets = [0x7FC0, 0x81C0, 0xFFC0, 0x101C0]

pub fn main() -> Nil {
  let filepath = case get_filepath() {
    Ok(name) -> name
    Error(Nil) -> panic as "No ROM file was provided."
  }

  io.println("Reading ROM from file: " <> filepath)
  let snes_rom = parse_rom(filepath)

  print_parsed_header(snes_rom.bits)
}

fn parse_rom(filepath: String) -> SNESRom {
  case simplifile.read_bits(filepath) {
    Ok(data) -> {
      let filetype = case string.split(filepath, ".") {
        parts -> {
          case list.last(parts) {
            Ok(name) -> name
            Error(_) -> "Unknown"
          }
        }
      }
      io.println("File type: " <> filetype)
      SNESRom(bits: data, filetype: filetype)
    }
    Error(_) -> panic as "Error: Could not read the file."
  }
}

fn get_filepath() -> Result(String, Nil) {
  case argv.load().arguments {
    [] -> Error(Nil)
    [name] -> Ok(name)
    [name, _options] -> Ok(name)
    _ -> Error(Nil)
  }
}

// Helper function to clean invalid characters from name (UTF-8 safe)
// Some old games use characters outside the ASCII/UTF-8 standard in the header
fn clean_header_name(raw_name: BitArray) -> String {
  case bit_array.to_string(raw_name) {
    Ok(s) -> {
      // Remove null bytes and trim whitespace
      s
      |> string.replace("\u{0000}", "")
      |> string.trim()
    }
    Error(_) -> "[Name with invalid characters]"
  }
}

fn parse_header(data: BitArray, offset_used: Int) -> Result(SNESHeader, Nil) {
  case data {
    <<
      name:bytes-size(21),
      _map_mode:size(8),
      _rom_type:size(8),
      _rom_size:size(8),
      _sram_size:size(8),
      region:int-size(8),
      _rest:bytes,
    >> -> {
      // We use our clean_header_name function instead of failing directly
      // This allows reading headers even if the name has garbage data
      let clean_name = clean_header_name(name)

      // Extra validation: If the name has invalid characters or is empty, we're probably
      // at the wrong offset (reading binary code as text)
      case clean_name {
        "[Name with invalid characters]" -> Error(Nil)
        "" -> Error(Nil)
        // Empty name (all nulls or whitespace)
        _ ->
          Ok(SNESHeader(
            name: clean_name,
            region: region,
            detected_offset: offset_used,
          ))
      }
    }
    _ -> Error(Nil)
  }
}

fn int_to_region(code: Int) -> String {
  case code {
    0 -> "Japan"
    1 -> "USA / North America"
    2 -> "Europe"
    _ -> "Other/Unknown (" <> int.to_string(code) <> ")"
  }
}

// Recursive function to try to find the header in the list of offsets
// Public for testing purposes
pub fn find_header_recursively(
  rom_data: BitArray,
  offsets: List(Int),
) -> Result(SNESHeader, Nil) {
  case offsets {
    [] -> Error(Nil)
    // Empty list, we tried everything and failed
    [current_offset, ..rest_offsets] -> {
      // Try to slice at the current offset
      let try_parse = case
        bit_array.slice(rom_data, at: current_offset, take: 64)
      {
        Ok(slice) -> parse_header(slice, current_offset)
        Error(_) -> Error(Nil)
      }

      // Check if it succeeded
      case try_parse {
        Ok(header) -> Ok(header)
        // Success! Return the header
        Error(_) -> find_header_recursively(rom_data, rest_offsets)
        // Failed! Try the next one (recursion)
      }
    }
  }
}

fn print_parsed_header(rom_data: BitArray) -> Nil {
  io.println("Searching for header at multiple addresses...")

  case find_header_recursively(rom_data, possible_offsets) {
    Ok(header) -> {
      let offset_hex = int.to_base16(header.detected_offset)
      io.println("--- SNES ROM INFO ---")
      io.println("Offset Found: 0x" <> offset_hex)
      io.println("Name: " <> header.name)
      io.println("Region: " <> int_to_region(header.region))
    }
    Error(_) -> {
      io.println(
        "Critical Error: Could not find a valid header at any standard address (LoROM/HiROM).",
      )
    }
  }
}
