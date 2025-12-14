import gleam/bit_array
import gleeunit
import gleeunit/should
import snes_reader.{SNESHeader}

pub fn main() -> Nil {
  gleeunit.main()
}

// Test helper to create a valid SNES header as BitArray
fn create_valid_header(name: String, region: Int) -> BitArray {
  let name_bytes = bit_array.from_string(name)
  let padding_size = 21 - bit_array.byte_size(name_bytes)
  let padding = <<0:size({ padding_size * 8 })>>
  let padded_name = bit_array.concat([name_bytes, padding])

  <<
    padded_name:bits,
    // name (21 bytes)
    0x20:8,
    // map_mode (1 byte)
    0x00:8,
    // rom_type (1 byte)
    0x09:8,
    // rom_size (1 byte - 512KB)
    0x00:8,
    // sram_size (1 byte)
    region:8,
    // region (1 byte)
    0x00:8,
    0x00:8,
    0x00:8,
    0x00:8,
    0x00:8,
    0x00:8,
    0x00:8,
    0x00:8,
    0x00:8,
    0x00:8,
    0x00:8,
    0x00:8,
    0x00:8,
    0x00:8,
    0x00:8,
    0x00:8,
    0x00:8,
    0x00:8,
    0x00:8,
    0x00:8,
    0x00:8,
    0x00:8,
    0x00:8,
    0x00:8,
    0x00:8,
    0x00:8,
    0x00:8,
    0x00:8,
    0x00:8,
    0x00:8,
    0x00:8,
    0x00:8,
    0x00:8,
    0x00:8,
    0x00:8,
    0x00:8,
    0x00:8,
    0x00:8,
  >>
}

// Test helper to create a LoROM with header at correct offset
fn create_lorom_with_header(name: String, region: Int) -> BitArray {
  let offset = 0x7FC0
  let header = create_valid_header(name, region)
  let padding = <<0:size({ offset * 8 })>>

  bit_array.concat([padding, header])
}

// Test helper to create a HiROM with header at correct offset
fn create_hirom_with_header(name: String, region: Int) -> BitArray {
  let offset = 0xFFC0
  let header = create_valid_header(name, region)
  let padding = <<0:size({ offset * 8 })>>

  bit_array.concat([padding, header])
}

// Tests for region conversion
pub fn int_to_region_japan_test() {
  let header_data = create_lorom_with_header("TEST GAME", 0)
  let result = snes_reader.find_header_recursively(header_data, [0x7FC0])

  case result {
    Ok(header) -> {
      header.region
      |> should.equal(0)
    }
    Error(_) -> panic as "Expected Ok, got Error"
  }
}

pub fn int_to_region_usa_test() {
  let header_data = create_lorom_with_header("TEST GAME", 1)
  let result = snes_reader.find_header_recursively(header_data, [0x7FC0])

  case result {
    Ok(header) -> {
      header.region
      |> should.equal(1)
    }
    Error(_) -> panic as "Expected Ok, got Error"
  }
}

pub fn int_to_region_europe_test() {
  let header_data = create_lorom_with_header("TEST GAME", 2)
  let result = snes_reader.find_header_recursively(header_data, [0x7FC0])

  case result {
    Ok(header) -> {
      header.region
      |> should.equal(2)
    }
    Error(_) -> panic as "Expected Ok, got Error"
  }
}

// Tests for header parsing
pub fn parse_header_valid_lorom_test() {
  let header_data = create_lorom_with_header("SUPER MARIO WORLD", 1)
  let result = snes_reader.find_header_recursively(header_data, [0x7FC0])

  case result {
    Ok(header) -> {
      header.name
      |> should.equal("SUPER MARIO WORLD")
      header.region
      |> should.equal(1)
      header.detected_offset
      |> should.equal(0x7FC0)
    }
    Error(_) -> panic as "Expected Ok, got Error"
  }
}

pub fn parse_header_valid_hirom_test() {
  let header_data = create_hirom_with_header("CHRONO TRIGGER", 1)
  let result = snes_reader.find_header_recursively(header_data, [0xFFC0])

  case result {
    Ok(header) -> {
      header.name
      |> should.equal("CHRONO TRIGGER")
      header.region
      |> should.equal(1)
      header.detected_offset
      |> should.equal(0xFFC0)
    }
    Error(_) -> panic as "Expected Ok, got Error"
  }
}

pub fn parse_header_with_spaces_test() {
  let header_data = create_lorom_with_header("GAME  ", 0)
  let result = snes_reader.find_header_recursively(header_data, [0x7FC0])

  case result {
    Ok(header) -> {
      // Name should be trimmed
      header.name
      |> should.equal("GAME")
    }
    Error(_) -> panic as "Expected Ok, got Error"
  }
}

pub fn parse_header_invalid_too_small_test() {
  let invalid_data = <<0x00:8, 0x00:8, 0x00:8>>
  let result = snes_reader.find_header_recursively(invalid_data, [0x7FC0])

  result
  |> should.be_error()
}

pub fn parse_header_all_zeros_test() {
  // Create a ROM filled with zeros (no valid header)
  let invalid_data = <<0:size({ 0x20000 * 8 })>>
  let result = snes_reader.find_header_recursively(invalid_data, [0x7FC0])

  result
  |> should.be_error()
}

// Tests for name cleaning
pub fn clean_header_name_valid_ascii_test() {
  let header_data = create_lorom_with_header("ZELDA", 1)
  let result = snes_reader.find_header_recursively(header_data, [0x7FC0])

  case result {
    Ok(header) -> {
      header.name
      |> should.equal("ZELDA")
    }
    Error(_) -> panic as "Expected Ok, got Error"
  }
}

pub fn clean_header_name_with_trim_test() {
  let header_data = create_lorom_with_header("  METROID  ", 0)
  let result = snes_reader.find_header_recursively(header_data, [0x7FC0])

  case result {
    Ok(header) -> {
      header.name
      |> should.equal("METROID")
    }
    Error(_) -> panic as "Expected Ok, got Error"
  }
}

// Test for multiple offset detection
pub fn find_header_tries_multiple_offsets_test() {
  // Create a ROM with header ONLY at HiROM offset (0xFFC0)
  // We need to put garbage at LoROM offsets to ensure it only matches HiROM
  let hirom_offset = 0xFFC0
  let lorom_offset = 0x7FC0

  // Create invalid data for LoROM position (all 0xFF)
  let lorom_garbage = <<0xFF:size({ 64 * 8 })>>
  let lorom_padding = <<0:size({ lorom_offset * 8 })>>

  // Create valid HiROM header
  let hirom_header = create_valid_header("FINAL FANTASY", 1)
  let hirom_padding_size = hirom_offset - lorom_offset - 64
  let hirom_padding = <<0:size({ hirom_padding_size * 8 })>>

  let rom_data =
    bit_array.concat([
      lorom_padding,
      lorom_garbage,
      hirom_padding,
      hirom_header,
    ])

  // Try all possible offsets - should skip LoROM and find it at 0xFFC0
  let result =
    snes_reader.find_header_recursively(rom_data, [
      0x7FC0, 0x81C0, 0xFFC0, 0x101C0,
    ])

  case result {
    Ok(header) -> {
      header.detected_offset
      |> should.equal(0xFFC0)
    }
    Error(_) -> panic as "Expected Ok, got Error"
  }
}

pub fn find_header_fails_when_no_valid_header_test() {
  // Create random garbage data
  let garbage = <<0xFF:8, 0xFF:8, 0xFF:8, 0xFF:8>>
  let result = snes_reader.find_header_recursively(garbage, [0x7FC0, 0xFFC0])

  result
  |> should.be_error()
}

pub fn snes_header_type_test() {
  let header = SNESHeader(name: "TEST", region: 1, detected_offset: 0x7FC0)

  header.name
  |> should.equal("TEST")
  header.region
  |> should.equal(1)
  header.detected_offset
  |> should.equal(0x7FC0)
}
