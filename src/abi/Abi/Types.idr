-- SPDX-License-Identifier: MPL-2.0
-- Copyright (c) 2026 Jonathan D.A. Jewell (hyperpolymath) <j.d.a.jewell@open.ac.uk>
--
||| ABI Type Definitions for intsoc-transactor
|||
||| Defines the Application Binary Interface for cross-language interop
||| between Rust core, Haskell parsers, and Zig FFI layer.
|||
||| Phase 3: These types will be used for the Haskell parser FFI bridge.
|||
||| The three bindings in the `Foreign` namespace below name the library
||| libintsoc_ffi. The Zig file ffi/zig/src/main.zig does not export their
||| symbols.
|||
||| Typecheck from the directory above this one:
||| `idris2 --typecheck abi.ipkg`.

module Abi.Types

import Data.Bits
import Data.So
import Data.Vect
import Decidable.Equality

%default total

--------------------------------------------------------------------------------
-- Platform Model
--------------------------------------------------------------------------------

||| Target platforms for the FFI bridge
public export
data Platform = Linux | MacOS | Windows | WASM | RISCV

||| Pointer size in bits per platform
public export
ptrSize : Platform -> Nat
ptrSize Linux = 64
ptrSize MacOS = 64
ptrSize Windows = 64
ptrSize WASM = 32
ptrSize RISCV = 64

||| Target platform. Fixed to Linux; nothing detects the platform.
public export
thisPlatform : Platform
thisPlatform = Linux

--------------------------------------------------------------------------------
-- Core Domain Types
--------------------------------------------------------------------------------

||| Internet Society organizations
public export
data Organization = IETF | IRTF | IAB | Independent | IANA | RFCEditor

||| Convert Organization to C integer
public export
orgToInt : Organization -> Bits8
orgToInt IETF = 0
orgToInt IRTF = 1
orgToInt IAB = 2
orgToInt Independent = 3
orgToInt IANA = 4
orgToInt RFCEditor = 5

||| Document format identifier
public export
data DocFormat = XmlV3 | XmlV2 | PlainText

||| Convert DocFormat to C integer
public export
docFormatToInt : DocFormat -> Bits8
docFormatToInt XmlV3 = 0
docFormatToInt XmlV2 = 1
docFormatToInt PlainText = 2

||| Severity level for check results
public export
data Severity = Info | Warning | Error | Fatal

||| Convert Severity to C integer. The codes increase in the order
||| Info, Warning, Error, Fatal.
public export
severityToInt : Severity -> Bits8
severityToInt Info = 0
severityToInt Warning = 1
severityToInt Error = 2
severityToInt Fatal = 3

||| Fix classification
public export
data Fixability = AutoSafe | Recommended | ManualOnly | NotFixable

||| Convert Fixability to C integer
public export
fixabilityToInt : Fixability -> Bits8
fixabilityToInt AutoSafe = 0
fixabilityToInt Recommended = 1
fixabilityToInt ManualOnly = 2
fixabilityToInt NotFixable = 3

--------------------------------------------------------------------------------
-- Result Codes
--------------------------------------------------------------------------------

||| Result codes for FFI operations. Codes 0 to 4 match the Zig
||| `Result = enum(c_int)` in ffi/zig/src/main.zig. That enum has no case for
||| `ParseFailed` (5) or `ValidationFailed` (6).
public export
data Result : Type where
  Ok : Result
  Error_ : Result
  InvalidParam : Result
  OutOfMemory : Result
  NullPointer : Result
  ParseFailed : Result
  ValidationFailed : Result

||| The C integer each constructor crosses the seam as
public export
resultCode : Result -> Bits32
resultCode Ok = 0
resultCode Error_ = 1
resultCode InvalidParam = 2
resultCode OutOfMemory = 3
resultCode NullPointer = 4
resultCode ParseFailed = 5
resultCode ValidationFailed = 6

||| Decode a C integer from the seam. Anything outside the table is Nothing:
||| the caller decides what an unknown code means.
public export
fromCode : Bits32 -> Maybe Result
fromCode 0 = Just Ok
fromCode 1 = Just Error_
fromCode 2 = Just InvalidParam
fromCode 3 = Just OutOfMemory
fromCode 4 = Just NullPointer
fromCode 5 = Just ParseFailed
fromCode 6 = Just ValidationFailed
fromCode _ = Nothing

||| The code table round-trips: decoding what we encode gives back the
||| constructor.
export
fromCodeResultCode : (r : Result) -> fromCode (resultCode r) = Just r
fromCodeResultCode Ok = Refl
fromCodeResultCode Error_ = Refl
fromCodeResultCode InvalidParam = Refl
fromCodeResultCode OutOfMemory = Refl
fromCodeResultCode NullPointer = Refl
fromCodeResultCode ParseFailed = Refl
fromCodeResultCode ValidationFailed = Refl

||| `Just` is injective (local, so the proof below needs no extra import).
justInjective : {0 x, y : a} -> Just x = Just y -> x = y
justInjective Refl = Refl

||| No two constructors share a code: the table is injective.
export
resultCodeInjective : (a, b : Result) -> resultCode a = resultCode b -> a = b
resultCodeInjective a b prf =
  justInjective (trans (sym (fromCodeResultCode a))
                       (trans (cong fromCode prf) (fromCodeResultCode b)))

||| Results are decidably equal (one clause per pair)
public export
implementation DecEq Result where
  decEq Ok Ok = Yes Refl
  decEq Ok Error_ = No (\case Refl impossible)
  decEq Ok InvalidParam = No (\case Refl impossible)
  decEq Ok OutOfMemory = No (\case Refl impossible)
  decEq Ok NullPointer = No (\case Refl impossible)
  decEq Ok ParseFailed = No (\case Refl impossible)
  decEq Ok ValidationFailed = No (\case Refl impossible)
  decEq Error_ Ok = No (\case Refl impossible)
  decEq Error_ Error_ = Yes Refl
  decEq Error_ InvalidParam = No (\case Refl impossible)
  decEq Error_ OutOfMemory = No (\case Refl impossible)
  decEq Error_ NullPointer = No (\case Refl impossible)
  decEq Error_ ParseFailed = No (\case Refl impossible)
  decEq Error_ ValidationFailed = No (\case Refl impossible)
  decEq InvalidParam Ok = No (\case Refl impossible)
  decEq InvalidParam Error_ = No (\case Refl impossible)
  decEq InvalidParam InvalidParam = Yes Refl
  decEq InvalidParam OutOfMemory = No (\case Refl impossible)
  decEq InvalidParam NullPointer = No (\case Refl impossible)
  decEq InvalidParam ParseFailed = No (\case Refl impossible)
  decEq InvalidParam ValidationFailed = No (\case Refl impossible)
  decEq OutOfMemory Ok = No (\case Refl impossible)
  decEq OutOfMemory Error_ = No (\case Refl impossible)
  decEq OutOfMemory InvalidParam = No (\case Refl impossible)
  decEq OutOfMemory OutOfMemory = Yes Refl
  decEq OutOfMemory NullPointer = No (\case Refl impossible)
  decEq OutOfMemory ParseFailed = No (\case Refl impossible)
  decEq OutOfMemory ValidationFailed = No (\case Refl impossible)
  decEq NullPointer Ok = No (\case Refl impossible)
  decEq NullPointer Error_ = No (\case Refl impossible)
  decEq NullPointer InvalidParam = No (\case Refl impossible)
  decEq NullPointer OutOfMemory = No (\case Refl impossible)
  decEq NullPointer NullPointer = Yes Refl
  decEq NullPointer ParseFailed = No (\case Refl impossible)
  decEq NullPointer ValidationFailed = No (\case Refl impossible)
  decEq ParseFailed Ok = No (\case Refl impossible)
  decEq ParseFailed Error_ = No (\case Refl impossible)
  decEq ParseFailed InvalidParam = No (\case Refl impossible)
  decEq ParseFailed OutOfMemory = No (\case Refl impossible)
  decEq ParseFailed NullPointer = No (\case Refl impossible)
  decEq ParseFailed ParseFailed = Yes Refl
  decEq ParseFailed ValidationFailed = No (\case Refl impossible)
  decEq ValidationFailed Ok = No (\case Refl impossible)
  decEq ValidationFailed Error_ = No (\case Refl impossible)
  decEq ValidationFailed InvalidParam = No (\case Refl impossible)
  decEq ValidationFailed OutOfMemory = No (\case Refl impossible)
  decEq ValidationFailed NullPointer = No (\case Refl impossible)
  decEq ValidationFailed ParseFailed = No (\case Refl impossible)
  decEq ValidationFailed ValidationFailed = Yes Refl

--------------------------------------------------------------------------------
-- Opaque Handles
--------------------------------------------------------------------------------

||| Opaque handle for library resources
||| Invariant: Handle pointer must be non-null
public export
record Handle where
  constructor MkHandle
  ptr : Bits64
  0 prf : So (ptr /= 0)

||| Returns Nothing if pointer is null
public export
createHandle : Bits64 -> Maybe Handle
createHandle 0 = Nothing
createHandle ptr = case decSo (ptr /= 0) of
  Yes p => Just (MkHandle ptr p)
  No _ => Nothing

||| Opaque handle for a parsed document
public export
data DocHandle : Type where
  MkDocHandle : (ptr : Bits64) -> {auto 0 nonNull : So (ptr /= 0)} -> DocHandle

||| Safely create a document handle
public export
createDocHandle : Bits64 -> Maybe DocHandle
createDocHandle 0 = Nothing
createDocHandle ptr = case decSo (ptr /= 0) of
  Yes p => Just (MkDocHandle ptr {nonNull = p})
  No _ => Nothing

||| Extract pointer from handle
public export
docHandlePtr : DocHandle -> Bits64
docHandlePtr (MkDocHandle ptr) = ptr

--------------------------------------------------------------------------------
-- C-Types Mapping
--------------------------------------------------------------------------------

||| Tagged types for C-FFI boundary
public export
data CType = CInt | CUInt | CLong | CULong | CPtrType

||| Pointer type for platform. It is `Bits64` for every platform.
public export
CPtr : Platform -> CType -> Type
CPtr p _ = Bits64

--------------------------------------------------------------------------------
-- Check Result ABI Struct
--------------------------------------------------------------------------------

||| Check result meant to be passed across the FFI boundary.
||| Intended as a fixed-size struct for the C ABI. No size or layout of it is
||| stated or checked here.
public export
record CheckResultABI where
  constructor MkCheckResultABI
  checkIdLen  : Bits16      -- Length of check ID string
  severity    : Bits8       -- Severity enum value
  category    : Bits8       -- CheckCategory enum value
  fixability  : Bits8       -- Fixability enum value
  padding     : Vect 3 Bits8 -- Explicit padding for alignment
  msgLen      : Bits32      -- Length of message string
  line        : Bits32      -- Source line number (0 = not applicable)

--------------------------------------------------------------------------------
-- FFI Declarations (Phase 3)
--------------------------------------------------------------------------------

namespace Foreign

  ||| Parse a document from source text.
  ||| Returns a raw pointer; see `createDocHandle`.
  export
  %foreign "C:intsoc_parse_document, libintsoc_ffi"
  prim__parseDocument : Bits64 -> Bits64 -> PrimIO Bits64

  ||| Get the number of check results for a document.
  export
  %foreign "C:intsoc_check_count, libintsoc_ffi"
  prim__checkCount : Bits64 -> PrimIO Bits32

  ||| Free a document handle.
  export
  %foreign "C:intsoc_free_document, libintsoc_ffi"
  prim__freeDocument : Bits64 -> PrimIO ()
