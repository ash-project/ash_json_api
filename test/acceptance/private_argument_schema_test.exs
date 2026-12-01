# SPDX-FileCopyrightText: 2019 ash_json_api contributors <https://github.com/ash-project/ash_json_api/graphs/contributors>
#
# SPDX-License-Identifier: MIT

defmodule Test.Acceptance.PrivateArgumentSchemaTest do
  @moduledoc """
  A `public?: false` argument is not accepted over JSON:API, so the JSON schema
  that request bodies are checked against must not list it either.
  """
  use ExUnit.Case, async: true

  defmodule Note do
    use Ash.Resource,
      domain: Test.Acceptance.PrivateArgumentSchemaTest.Domain,
      data_layer: Ash.DataLayer.Ets,
      extensions: [AshJsonApi.Resource]

    ets do
      private?(true)
    end

    json_api do
      type "note"

      routes do
        base "/notes"
        get :read
        post :create
        patch :update
      end
    end

    actions do
      defaults([:read])

      create :create do
        accept([:title])
        argument(:tag, :string, public?: true)
        argument(:skip_review_token, :string, public?: false)
      end

      update :update do
        accept([:title])
        argument(:skip_review_token, :string, public?: false)
      end
    end

    attributes do
      uuid_primary_key(:id)
      attribute(:title, :string, public?: true)
    end
  end

  defmodule Domain do
    use Ash.Domain,
      otp_app: :ash_json_api,
      extensions: [AshJsonApi.Domain]

    json_api do
      authorize? false
      log_errors? false
    end

    resources do
      resource Note
    end
  end

  defmodule Router do
    use AshJsonApi.Router, domain: Domain
  end

  import AshJsonApi.Test

  setup do
    Application.put_env(:ash_json_api, Domain, json_api: [test_router: Router])
    :ok
  end

  defp attribute_properties(method) do
    [Domain]
    |> AshJsonApi.JsonSchema.generate()
    |> Map.fetch!("links")
    |> Enum.find(&(&1["method"] == method))
    |> get_in(["schema", "properties", "data", "properties", "attributes", "properties"])
  end

  describe "the JSON schema" do
    test "a create route lists public arguments and leaves out private ones" do
      properties = attribute_properties("POST")

      assert Map.has_key?(properties, "title")
      assert Map.has_key?(properties, "tag")
      refute Map.has_key?(properties, "skip_review_token")
    end

    test "an update route leaves out private arguments" do
      properties = attribute_properties("PATCH")

      assert Map.has_key?(properties, "title")
      refute Map.has_key?(properties, "skip_review_token")
    end
  end

  describe "requests" do
    test "a private argument's name is refused like a name that exists nowhere" do
      private =
        post(Domain, "/notes", body(%{title: "a", skip_review_token: "x"}), status: 400)

      unknown = post(Domain, "/notes", body(%{title: "a", nothing_here: "x"}), status: 400)

      assert [%{"code" => "invalid_body"}] = private.resp_body["errors"]
      assert [%{"code" => "invalid_body"}] = unknown.resp_body["errors"]
    end

    test "a public argument is still accepted" do
      post(Domain, "/notes", body(%{title: "a", tag: "x"}), status: 201)
    end
  end

  defp body(attributes), do: %{data: %{type: "note", attributes: attributes}}
end
