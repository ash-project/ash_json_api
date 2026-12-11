# SPDX-FileCopyrightText: 2019 ash_json_api contributors <https://github.com/ash-project/ash_json_api/graphs/contributors>
#
# SPDX-License-Identifier: MIT

defmodule AshJsonApi.Plug.ParserTest do
  use ExUnit.Case, async: true

  import ExUnit.CaptureIO

  defp parser_opts do
    Plug.Parsers.init(parsers: [AshJsonApi.Plug.Parser], pass: ["*/*"], json_decoder: Jason)
  end

  defp parse(multipart) do
    :post
    |> Plug.Test.conn("/", Multipart.body_binary(multipart))
    |> Plug.Conn.put_req_header(
      "content-type",
      Multipart.content_type(multipart, "multipart/x.ash+form-data")
    )
    |> Plug.Parsers.call(parser_opts())
  end

  defp data_part(json) do
    Multipart.Part.file_content_field("data", json, "data", [],
      content_type: "application/vnd.api+json"
    )
  end

  test "init does not warn" do
    assert capture_io(:stderr, &parser_opts/0) == ""
  end

  test "decodes the data part and puts the uploads in it" do
    conn =
      Multipart.new()
      |> Multipart.add_part(
        data_part(~s({"type": "author", "attributes": {"file": "upload_ref"}}))
      )
      |> Multipart.add_part(
        Multipart.Part.file_content_field("upload_ref", "file content", "upload_ref", [],
          filename: "import.txt",
          content_type: "text/plain"
        )
      )
      |> parse()

    assert %{
             "data" => %{
               "type" => "author",
               "attributes" => %{"file" => %Plug.Upload{filename: "import.txt"} = upload}
             }
           } = conn.body_params

    assert File.read!(upload.path) == "file content"
  end

  test "raises a parse error for an invalid data part" do
    assert_raise Plug.Parsers.ParseError, fn ->
      Multipart.new()
      |> Multipart.add_part(data_part("{not json"))
      |> parse()
    end
  end
end
