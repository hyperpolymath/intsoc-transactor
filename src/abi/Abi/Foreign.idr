||| SPDX-License-Identifier: MPL-2.0
||| Foreign Function Interface Declarations for INTSOC_TRANSACTOR
|||
||| Raw FFI calls into libintsoc_transactor and their wrappers. The Zig side is
||| ffi/zig/src/main.zig. Nothing here has been linked against it or run.

module Abi.Foreign

import Abi.Types
import Abi.Layout

%default total

--------------------------------------------------------------------------------
-- Library Lifecycle
--------------------------------------------------------------------------------

||| Initialize the library (Zig: returns ?*Handle, null on failure)
export
%foreign "C:intsoc_transactor_init, libintsoc_transactor"
prim__init : PrimIO Bits64

||| Wrapper for library initialization: Nothing on a null pointer
export
init : IO (Maybe Handle)
init = do
  ptr <- primIO prim__init
  pure (createHandle ptr)

||| Clean up library resources (Zig: accepts null)
export
%foreign "C:intsoc_transactor_free, libintsoc_transactor"
prim__free : Bits64 -> PrimIO ()

||| Wrapper for cleanup
export
free : Handle -> IO ()
free h = primIO (prim__free h.ptr)

--------------------------------------------------------------------------------
-- Core Operations
--------------------------------------------------------------------------------

||| Example operation: process data. The Zig side returns `Result` as a c_int
||| code (0 = ok): see Abi.Types.resultCode.
export
%foreign "C:intsoc_transactor_process, libintsoc_transactor"
prim__process : Bits64 -> Bits32 -> PrimIO Bits32

||| Wrapper. Right () on code 0; Left on any other known code; an unknown code
||| is reported as Error_.
export
process : Handle -> Bits32 -> IO (Either Result ())
process h input = do
  code <- primIO (prim__process h.ptr input)
  pure $ case fromCode code of
    Just Ok => Right ()
    Just r  => Left r
    Nothing => Left Error_

--------------------------------------------------------------------------------
-- String Operations
--------------------------------------------------------------------------------

||| Convert C string to Idris String
export
%foreign "support:idris2_getString, libidris2_support"
prim__getString : Bits64 -> String

||| Free C string
export
%foreign "C:intsoc_transactor_free_string, libintsoc_transactor"
prim__freeString : Bits64 -> PrimIO ()

||| Get string result from library
export
%foreign "C:intsoc_transactor_get_string, libintsoc_transactor"
prim__getResult : Bits64 -> PrimIO Bits64

||| String getter: Nothing on a null pointer, otherwise the string is read and
||| then the C string is freed
export
getString : Handle -> IO (Maybe String)
getString h = do
  ptr <- primIO (prim__getResult h.ptr)
  if ptr == 0
    then pure Nothing
    else do
      let str = prim__getString ptr
      primIO (prim__freeString ptr)
      pure (Just str)

--------------------------------------------------------------------------------
-- Array/Buffer Operations
--------------------------------------------------------------------------------

||| Process array data
export
%foreign "C:intsoc_transactor_process_array, libintsoc_transactor"
prim__processArray : Bits64 -> Bits64 -> Bits32 -> PrimIO Bits32

||| Array processor wrapper. The buffer address and length are passed through
||| unchecked. An unknown code is reported as Error_.
export
processArray : Handle -> (buffer : Bits64) -> (len : Bits32) -> IO (Either Result ())
processArray h buf len = do
  code <- primIO (prim__processArray h.ptr buf len)
  pure $ case fromCode code of
    Just Ok => Right ()
    Just r  => Left r
    Nothing => Left Error_

--------------------------------------------------------------------------------
-- Error Handling
--------------------------------------------------------------------------------

||| Get last error message
export
%foreign "C:intsoc_transactor_last_error, libintsoc_transactor"
prim__lastError : PrimIO Bits64

||| Retrieve last error as string
export
lastError : IO (Maybe String)
lastError = do
  ptr <- primIO prim__lastError
  if ptr == 0
    then pure Nothing
    else pure (Just (prim__getString ptr))

||| Get error description for result code
export
errorDescription : Result -> String
errorDescription Ok = "Success"
errorDescription Error_ = "Generic error"
errorDescription InvalidParam = "Invalid parameter"
errorDescription OutOfMemory = "Out of memory"
errorDescription NullPointer = "Null pointer"
errorDescription ParseFailed = "Parse failed"
errorDescription ValidationFailed = "Validation failed"

--------------------------------------------------------------------------------
-- Version Information
--------------------------------------------------------------------------------

||| Get library version
export
%foreign "C:intsoc_transactor_version, libintsoc_transactor"
prim__version : PrimIO Bits64

||| Get version as string
export
version : IO String
version = do
  ptr <- primIO prim__version
  pure (prim__getString ptr)

||| Get library build info
export
%foreign "C:intsoc_transactor_build_info, libintsoc_transactor"
prim__buildInfo : PrimIO Bits64

||| Get build information
export
buildInfo : IO String
buildInfo = do
  ptr <- primIO prim__buildInfo
  pure (prim__getString ptr)

--------------------------------------------------------------------------------
-- Callback Support
--------------------------------------------------------------------------------

||| Callback function type (C ABI)
public export
Callback : Type
Callback = Bits64 -> Bits32 -> Bits32

||| Register a callback. There is no wrapper: a `Callback` cannot be converted
||| to the `AnyPtr` that this binding takes.
export
%foreign "C:intsoc_transactor_register_callback, libintsoc_transactor"
prim__registerCallback : Bits64 -> AnyPtr -> PrimIO Bits32

--------------------------------------------------------------------------------
-- Utility Functions
--------------------------------------------------------------------------------

||| Check if library is initialized
export
%foreign "C:intsoc_transactor_is_initialized, libintsoc_transactor"
prim__isInitialized : Bits64 -> PrimIO Bits32

||| Check initialization status
export
isInitialized : Handle -> IO Bool
isInitialized h = do
  flag <- primIO (prim__isInitialized h.ptr)
  pure (flag /= 0)
