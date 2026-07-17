#!/usr/bin/env swift
// Generates Horology's offline city database from a GeoNames dump.
//
// Usage:
//   curl -O https://download.geonames.org/export/dump/cities15000.zip
//   unzip cities15000.zip
//   swift Tools/generate-cities.swift cities15000.txt Core/Sources/TimeKit/Resources/cities.json
//
// The output is committed to the repo — this tool runs manually when we want
// to refresh the data, never as part of the build.
//
// Data license: GeoNames is CC-BY 4.0. The app credits it in Settings → About
// ("City data © GeoNames.org, CC-BY 4.0") and in the README.
//
// Filtering: the dump contains ~34k places with population > 15k. We keep
// places with population ≥ 40,000 PLUS every national capital, landing at
// ~15k entries (~1.5 MB of JSON) — a good size/coverage balance.

import Foundation

let arguments = CommandLine.arguments
guard arguments.count == 3 else {
    print("Usage: swift generate-cities.swift <cities15000.txt> <output.json>")
    exit(1)
}

let inputPath = arguments[1]
let outputPath = arguments[2]

guard let raw = try? String(contentsOfFile: inputPath, encoding: .utf8) else {
    print("Could not read \(inputPath)")
    exit(1)
}

// The compact on-disk shape. Single-letter keys keep the shipped file small;
// TimeKit's `City` decodes them back into full names.
struct CompactCity: Codable {
    let i: Int32     // GeoNames id
    let n: String    // display name (UTF-8, e.g. "Köln")
    let a: String    // ASCII name (e.g. "Koln") — helps search
    let c: String    // ISO country code
    let z: String    // IANA time-zone identifier
    let la: Double   // latitude
    let lo: Double   // longitude
    let p: Int32     // population — used for search ranking
}

let minimumPopulation = 40_000
var cities: [CompactCity] = []
var skippedBadZone = 0

// GeoNames is tab-separated; the column layout is documented in their readme.
for line in raw.split(separator: "\n") {
    let cols = line.split(separator: "\t", omittingEmptySubsequences: false)
    guard cols.count >= 19 else { continue }

    let featureCode = String(cols[7])       // "PPLC" = national capital
    let population = Int(cols[14]) ?? 0
    guard population >= minimumPopulation || featureCode == "PPLC" else { continue }

    let zoneID = String(cols[17])
    // Every zone must be resolvable on-device; a city with a broken zone
    // would crash the whole point of the app.
    guard TimeZone(identifier: zoneID) != nil else {
        skippedBadZone += 1
        continue
    }

    guard
        let id = Int32(cols[0]),
        let lat = Double(cols[4]),
        let lon = Double(cols[5])
    else { continue }

    cities.append(CompactCity(
        i: id,
        n: String(cols[1]),
        a: String(cols[2]),
        c: String(cols[8]),
        z: zoneID,
        la: lat,
        lo: lon,
        p: Int32(clamping: population)
    ))
}

// Biggest cities first: search ranking gets a head start, and the first
// results a user ever sees are the world's major cities.
cities.sort { $0.p > $1.p }

let encoder = JSONEncoder()
// No pretty-printing: whitespace would double the file size.
let data = try! encoder.encode(cities)
try! data.write(to: URL(fileURLWithPath: outputPath))

let megabytes = String(format: "%.2f", Double(data.count) / 1_048_576)
print("Wrote \(cities.count) cities (\(megabytes) MB) to \(outputPath)")
if skippedBadZone > 0 {
    print("Skipped \(skippedBadZone) entries with unresolvable time zones")
}
