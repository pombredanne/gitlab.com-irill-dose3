(**************************************************************************************)
(*  Copyright (C) 2009 Pietro Abate <pietro.abate@pps.jussieu.fr>                     *)
(*  Copyright (C) 2009 Mancoosi Project                                               *)
(*                                                                                    *)
(*  This library is free software: you can redistribute it and/or modify              *)
(*  it under the terms of the GNU Lesser General Public License as                    *)
(*  published by the Free Software Foundation, either version 3 of the                *)
(*  License, or (at your option) any later version.  A special linking                *)
(*  exception to the GNU Lesser General Public License applies to this                *)
(*  library, see the COPYING file for more information.                               *)
(**************************************************************************************)

open ExtLib
open Dose_common

include Util.Logging (struct
  let label = "dose_common.input"
end)

(*
exception Executable_not_found of string

(* once we can use ocaml 4.08 we can replace Unix.open_process_in with
 * Unix.open_process_args_in like this:
 * let ch = Unix.open_process_args_in (which "zcat") [| "zcat"; file |] in
 * this avoids spawning /bin/sh and avoids having to quote the arguments
 * *)
let which name =
  if String.exists name Filename.dir_sep then
    try
      Unix.access name [Unix.X_OK] ;
      name
    with Unix.Unix_error _ -> raise (Executable_not_found name)
  else
    let paths =
      try String.nsplit (Sys.getenv "PATH") ":" with Not_found -> []
    in
    let paths =
      match paths with
      | [] -> ["/usr/sbin"; "/usr/bin"; "/sbin"; "/bin"]
      | x -> x
    in
    let paths =
      List.filter_map
        (fun p ->
          let path = Filename.concat p name in
          try
            Unix.access path [Unix.X_OK] ;
            Some path
          with Unix.Unix_error _ -> None)
        paths
    in
    match paths with [] -> raise (Executable_not_found name) | x :: _ -> x
 *)

let gzip_open_file file =
  let ch = Unix.open_process_in (Filename.quote_command "zcat" [file]) in
  let read ch = try input ch with End_of_file -> raise IO.No_more_input in
  IO.create_in
    ~read:(fun () -> input_char ch)
    ~input:(read ch)
    ~close:(fun () -> close_in ch)

let xz_open_file file =
  let ch = Unix.open_process_in (Filename.quote_command "xzcat" [file]) in
  let read ch = try input ch with End_of_file -> raise IO.No_more_input in
  IO.create_in
    ~read:(fun () -> input_char ch)
    ~input:(read ch)
    ~close:(fun () -> close_in ch)

let bzip_open_file file =
  let ch = Unix.open_process_in (Filename.quote_command "bzcat" [file]) in
  let read ch = try input ch with End_of_file -> raise IO.No_more_input in
  IO.create_in
    ~read:(fun () -> input_char ch)
    ~input:(read ch)
    ~close:(fun () -> close_in ch)

let std_open_file file = IO.input_channel (open_in file)

let open_ch ch = IO.input_channel ch

let close_ch ch = IO.close_in ch

exception File_empty

let open_file file =
  if not (Sys.file_exists file) then fatal "Input file %s does not exist." file
  else if (Unix.stat file).Unix.st_size = 0 then (
    warning "Input file %s is empty" file ;
    raise File_empty)
  else
    let openfun =
      try
        let ch = open_in file in
        let openfun =
          match input_byte ch with
          (* gzip magic is 0x1f 0x8b *)
          | 0x1f -> (
              match input_byte ch with
              | 0x8b -> gzip_open_file
              | _ -> std_open_file)
          (* bz2 magic is "BZh" *)
          | 0x42 -> (
              match input_byte ch with
              | 0x5a -> (
                  match input_byte ch with
                  | 0x68 -> bzip_open_file
                  | _ -> std_open_file)
              | _ -> std_open_file)
          (* xz magic is 0xfd "7zXZ" *)
          | 0xfd -> (
              match input_byte ch with
              | 0x37 -> (
                  match input_byte ch with
                  | 0x7a -> (
                      match input_byte ch with
                      | 0x58 -> (
                          match input_byte ch with
                          | 0x5a -> xz_open_file
                          | _ -> std_open_file)
                      | _ -> std_open_file)
                  | _ -> std_open_file)
              | _ -> std_open_file)
          | _ -> std_open_file
        in
        close_in ch ;
        openfun
      with End_of_file -> std_open_file
    in
    openfun file

let parse_uri s =
  let url = Url.of_string s in
  let path = url.Url.path in
  (url.Url.scheme, (None, None, None, None, path), None)

let guess_format urilist =
  match List.flatten urilist with
  | uri :: _ ->
      let (p, _, _) = parse_uri uri in
      p
  | _ -> fatal "Impossible to guess input format"
