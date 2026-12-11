# SPDX-FileCopyrightText: 2019 ash_json_api contributors <https://github.com/ash-project/ash_json_api/graphs/contributors>
#
# SPDX-License-Identifier: MIT

defmodule AshJsonApi.Plug.Parser do
  @moduledoc """
  Extracts ash multipart request body.

  For use with `Plug.Parsers`, as in the example below.

  ## Examples

  Should be used with `Plug.Parsers`:

      plug Plug.Parsers,
        parsers: [:urlencoded, :multipart, :json, #{inspect(__MODULE__)}],
        pass: ["*/*"],
        json_decoder: Jason

  ## Protocol

  To use files in your request, send a
  [multipart](https://developer.mozilla.org/en-US/docs/Web/HTTP/Basics_of_HTTP/MIME_types#multipart)
  with the content type `multipart/x.ash+form-data`. The request MUST
  contain a JSON object with the key `data` and the value of the object you want
  to send.

  The request MAY contain other keys with the value of the file you want to
  send. The parser will walk through all of the `data` JSON and replace each
  string equal to a part name with the content of the part. This means that if
  you have a part named `users_csv` and a key in the `data` JSON object with the
  value `users_csv`, the parser will replace the string with the content of the
  part.

  > #### Conflicting Part names {:.warning}
  >
  > Ensure that each part name is unique and does not naturally occur inside as
  > a string in the `data` JSON object. If a part name is found in the `data`
  > JSON object, the parser will replace it with the content of the part.
  >
  > It is recommended to use a unique value like a UUID as the part name.

  ## Example HTTP Message

  ```
  POST /action
  Host: example.com
  Content-Length: 2740
  Content-Type: multipart/x.ash+form-data; boundary=abcde12345
  --abcde12345
  Content-Disposition: form-data; name="data"
  Content-Type: application/vnd.api+json

  {"users": "users_csv", "meatdata": "metadata_json"}
  --abcde12345
  Content-Disposition: form-data; name="users_csv"; filename="users.csv"
  Content-Type: text/csv

  [file content goes here]
  --abcde12345
  Content-Disposition: form-data; name="metadata_json"; filename="metadata.json"
  Content-Type: application/json

  [file content goes there]
  --abcde12345--
  ```
  """

  alias Plug.Parsers.JSON
  alias Plug.Parsers.MULTIPART

  @behaviour Plug.Parsers

  @typep json_node() ::
           integer()
           | binary()
           | float()
           | boolean()
           | nil
           | [json_node()]
           | %{optional(String.t()) => json_node()}
  @typep part_acc() :: {json_node(), Plug.Conn.Query.decoder(), json_opts :: term()}

  @json_opts_key :ash_json_api_json_opts

  @doc false
  @impl Plug.Parsers
  def init(opts) do
    json_opts =
      opts
      |> Keyword.put_new(:body_reader, {__MODULE__, :read_part, []})
      |> JSON.init()

    opts
    |> Keyword.put_new(:multipart_to_params, __MODULE__)
    |> Keyword.put(@json_opts_key, json_opts)
    |> MULTIPART.init()
  end

  @doc false
  @impl Plug.Parsers
  def parse(conn, "multipart", "x.ash+form-data", headers, opts),
    do:
      MULTIPART.parse(
        conn,
        "multipart",
        "mixed",
        headers,
        opts
      )

  def parse(conn, _type, _subtype, _headers, _opts), do: {:next, conn}

  @doc false
  def read_part(%Plug.Conn{private: %{__MODULE__ => part}} = conn, _opts),
    do: {:ok, part, %Plug.Conn{conn | private: Map.delete(conn.private, __MODULE__)}}

  # The `:multipart_to_params` callbacks of `Plug.Parsers.MULTIPART`.

  @doc false
  @spec decode_init(opts :: Keyword.t()) :: part_acc()
  def decode_init(opts),
    do: {%{}, Plug.Conn.Query.decode_init(opts), Keyword.fetch!(opts, @json_opts_key)}

  @doc false
  @spec decode_each(
          part ::
            {name :: String.t() | nil, headers :: Plug.Conn.headers(),
             body :: binary() | Plug.Upload.t()},
          part_acc :: part_acc()
        ) :: part_acc()
  def decode_each(part, acc), do: decode_part(part, acc, false)

  @doc false
  @spec decode_done(part_acc :: part_acc()) :: %{String.t() => json_node()}
  def decode_done({data, query_acc, _json_opts}),
    do: %{"data" => integrate_uploads(data, Plug.Conn.Query.decode_done(query_acc))}

  # sobelow_skip ["Traversal.FileModule"]
  defp decode_part(
         {"data", part_headers, %Plug.Upload{path: path}} = part,
         {data, query_acc, json_opts} = acc,
         false
       )
       when data == %{} do
    with {:ok, type, subtype, _params} <- extract_part_type(part_headers),
         content = File.read!(path),
         conn = %Plug.Conn{private: %{__MODULE__ => content}},
         {:ok, data, _conn} <- JSON.parse(conn, type, subtype, part_headers, json_opts) do
      {data, query_acc, json_opts}
    else
      {:error, reason} when reason in [:invalid_mime_type, :no_content_type] ->
        decode_part(part, acc, true)

      {:next, _conn} ->
        decode_part(part, acc, true)

      {:error, :too_large, _conn} ->
        raise Plug.Parsers.RequestTooLargeError
    end
  end

  defp decode_part(part, {data, query_acc, json_opts}, _force_generic),
    do: {data, Plug.Conn.Query.decode_each(part, query_acc), json_opts}

  @spec extract_part_type(part_headers :: Plug.Conn.headers()) ::
          {:ok, type :: binary(), subtype :: binary(), params :: Plug.Conn.Utils.params()}
          | {:error, :invalid_mime_type | :no_content_type}
  defp extract_part_type(part_headers) do
    case List.keyfind(part_headers, "content-type", 0) do
      {"content-type", content_type} ->
        case Plug.Conn.Utils.content_type(content_type) do
          {:ok, type, subtype, params} -> {:ok, type, subtype, params}
          :error -> {:error, :invalid_mime_type}
        end

      _ ->
        {:error, :no_content_type}
    end
  end

  @spec integrate_uploads(
          node :: json_node(),
          uploads :: %{optional(String.t()) => Plug.Upload.t()}
        ) :: json_node()
  defp integrate_uploads(node, uploads) when is_map(node),
    do: Map.new(node, fn {k, v} -> {k, integrate_uploads(v, uploads)} end)

  defp integrate_uploads(node, uploads) when is_list(node),
    do: Enum.map(node, &integrate_uploads(&1, uploads))

  defp integrate_uploads(node, uploads) when is_binary(node), do: Map.get(uploads, node, node)
  defp integrate_uploads(node, _uploads), do: node
end
