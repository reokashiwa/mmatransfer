# MMAtransfer

A lightweight, Ruby-based toolkit for indexing, managing, copying, and transferring large collections of media files using content-based identifiers.

![Language](https://img.shields.io/badge/language-Ruby-CC342D)
![License](https://img.shields.io/badge/license-MIT-blue)

## Overview

Managing a large collection of media files over an extended period of time presents several challenges:

- Filename collisions and inconsistent naming conventions.
- Duplicate files distributed across multiple storage devices.
- Migration between different storage systems and operating systems.
- Preservation of file metadata independently of physical storage locations.

MMAtransfer addresses these challenges by using message digests as content-based identifiers and maintaining file metadata in a persistent database.

The software originated from a personal media archiving project started in 2010, which has since grown to encompass more than 400 TB of media files across multiple generations of storage systems.

## Features

- Content-based file identification using configurable message digest algorithms.
- Media metadata extraction using FFmpeg.
- Persistent metadata storage using Ruby PStore.
- Index-only operation without copying or transferring media files.
- Local file copying and remote file transfer.
- Digest-based filenames at storage destinations.
- Database inspection and export in CSV or TSV format.

## Components

| Component | Description |
|---|---|
| `mmatransfer.rb` | Index, copy, and transfer media files. |
| `mmadb.rb` | Inspect, export, and manage metadata records. |
| `delstore.rb` | Legacy utility for deleting database records. |
| Other Ruby and shell scripts | Auxiliary utilities developed for historical archive management workflows. |

## Requirements

- Ruby
- PStore, YAML, and OpenSSL libraries for Ruby
- FFmpeg
- HighLine gem for database management utilities

Install HighLine if it is not already available:

```sh
gem install highline
```

Additional external commands are required depending on the selected transfer method.

## Getting Started

Clone the repository:

```sh
git clone https://github.com/reokashiwa/mmatransfer.git
cd mmatransfer
```

Create a local configuration file from the provided example:

```sh
cp conf.example.yaml conf.yaml
```

The minimum configuration for index mode is:

```yaml
DIGEST_ALGORITHM: MD5
FFMPEG_PATH: ffmpeg
```

Ensure that FFmpeg is available in your PATH, or specify its executable path explicitly.

## Operation Modes

MMAtransfer supports three operation modes.

| Mode | Description |
|---|---|
| `index` | Calculate message digests and register metadata without copying files. |
| `copy` | Index media files and copy them to a local or mounted storage destination. |
| `transfer` | Index media files and transfer them to a remote storage system. |

The default operation mode is `index`.

### Index a single file

```sh
ruby mmatransfer.rb \
    --mode index \
    --target-file "/path/to/movie.ts" \
    --indexfile index.db
```

### Index files in a directory

```sh
ruby mmatransfer.rb \
    --mode index \
    --target-directory "/path/to/media" \
    --indexfile index.db
```

The current directory scanning implementation examines immediate directory entries matching `.mpg`, `.ts`, or `.m2ts` patterns. Recursive directory traversal is not yet implemented.

### Copy media files

For Unix-like environments, configure the local copy method as follows:

```yaml
DIGEST_ALGORITHM: MD5
FFMPEG_PATH: ffmpeg
TRANSFER_METHOD: CP
CP_DESTINATION_PATH: /path/to/destination
```

Then execute:

```sh
ruby mmatransfer.rb \
    --mode copy \
    --target-directory "/path/to/media" \
    --indexfile index.db
```

The destination filename is derived from the message digest.

### Transfer methods

The following transfer backends are currently implemented:

| Method | Operation mode | Backend |
|---|---|---|
| `CP` | `copy` | Unix cp |
| `CopyItem` | `copy` | Windows PowerShell Copy-Item |
| `WINCP` | `copy` | Windows copy command |
| `GSISCP` | `transfer` | Globus Toolkit GSISCP |

Some transfer backends originate from historical storage environments and may require adaptation to current operating systems and software versions.

## Command-Line Options

### mmatransfer.rb

| Option | Description | Default |
|---|---|---|
| `-f`, `--target-file` | Target media file | |
| `-d`, `--target-directory` | Target directory | |
| `-i`, `--indexfile` | PStore database file | `index.db` |
| `-c`, `--configfile` | YAML configuration file | `conf.yaml` |
| `-m`, `--mode` | Operation mode | `index` |
| `-h`, `--help` | Display help | |

## Metadata Database

Metadata records are stored in a Ruby PStore database, with the message digest as the primary key.

Each record may contain the following attributes:

| Attribute | Description |
|---|---|
| `basename` | Original filename |
| `filesize` | File size in bytes |
| `ctime` | Filesystem ctime |
| `duration` | Media duration |
| `start` | Media start time |
| `bitrate` | Media bitrate |
| `width` | Video width |
| `height` | Video height |

### Inspect database contents

Export records in TSV format:

```sh
ruby mmadb.rb --indexfile index.db --tsv-output
```

Export records in CSV format:

```sh
ruby mmadb.rb --indexfile index.db --csv-output
```

Save the output to a file:

```sh
ruby mmadb.rb -i index.db -t > inventory.tsv
```

### Delete database records

```sh
ruby mmadb.rb --indexfile index.db --delete '^DIGEST$'
```

The argument is interpreted as a regular expression matching message digest keys. Confirmation is requested before deleting each matching record.

Deleting a database record does not delete the corresponding media file.

## Current Limitations

MMAtransfer is undergoing modernization while maintaining compatibility with existing PStore databases.

- Media metadata is currently extracted from FFmpeg diagnostic output.
- Existing message digests may be reused when the filename and file size match an existing record.
- Directory scanning is not recursive.
- Physical storage locations are not yet managed independently of content records.
- Copy and transfer operations do not yet provide end-to-end integrity verification.
- CSV output does not yet implement full CSV escaping.
- Some historical utility scripts may require environment-specific modifications.

Back up existing databases before performing database maintenance operations. Only open trusted PStore database files.

## Development Roadmap

- [x] Separation of index, copy, and transfer operation modes.
- [x] Separation of source code and operational data.
- [x] Rename the database management utility to mmadb.rb.
- [ ] Structured metadata extraction using ffprobe JSON output.
- [ ] Improved filesystem metadata collection.
- [ ] Recursive directory scanning.
- [ ] Improved inventory inspection and export.
- [ ] Separation of content identifiers and physical storage locations.
- [ ] Reliable copy and transfer verification.
- [ ] Automated testing across operating systems.

## Repository Policy

This repository contains source code, documentation, and example configuration files only.

Media files, metadata databases, generated inventories, and site-specific configuration files are maintained separately and are not included in the public repository.

## License

MMAtransfer is distributed under the MIT License. See [LICENSE](LICENSE) for details.
