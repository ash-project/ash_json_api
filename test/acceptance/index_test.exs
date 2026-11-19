# SPDX-FileCopyrightText: 2019 ash_json_api contributors <https://github.com/ash-project/ash_json_api/graphs/contributors>
#
# SPDX-License-Identifier: MIT

defmodule Test.Acceptance.IndexTest do
  use ExUnit.Case, async: true

  defmodule Post do
    use Ash.Resource,
      domain: Test.Acceptance.IndexTest.Domain,
      data_layer: Ash.DataLayer.Ets,
      extensions: [
        AshJsonApi.Resource
      ]

    ets do
      private?(true)
    end

    json_api do
      type("post")
      default_fields [:name, :content, :literal_calc, :self_name]

      routes do
        base("/posts")

        index :read do
          metadata(fn query, results, request ->
            %{
              "foo" => "bar"
            }
          end)
        end

        index :read do
          route "/read2"
          default_fields [:not_present_by_default]
        end

        index :fake_list do
          route "/fake"
        end
      end
    end

    actions do
      default_accept(:*)
      defaults([:create, :read, :update, :destroy])

      action :fake_list, {:array, :struct} do
        constraints(items: [instance_of: __MODULE__])

        run(fn _input, _ ->
          {:ok,
           [
             %__MODULE__{
               name: "foo"
             },
             %__MODULE__{
               name: "bar"
             }
           ]}
        end)
      end
    end

    attributes do
      uuid_primary_key(:id)
      attribute(:name, :string, public?: true)
      attribute(:content, :string, public?: true)
      attribute(:not_present_by_default, :string, public?: true)
    end

    aggregates do
      first(:self_name, [:self], :name)
    end

    relationships do
      has_one :self, __MODULE__ do
        source_attribute(:id)
        destination_attribute(:id)
      end
    end

    calculations do
      calculate :name_twice, :string, concat([:name, :name], arg(:separator)) do
        argument(:separator, :string, default: "-")
        public?(true)
      end

      calculate :name_tripled, :string, concat([:name, :name, :name], arg(:separator)) do
        argument(:separator, :string, default: "-")
        public?(true)
      end

      calculate(:literal_calc, :string, expr("calc"))

      calculate :non_field_calc, :string, expr("nf: " <> name) do
        public?(true)
        field?(false)
      end
    end
  end

  defmodule Domain do
    use Ash.Domain,
      otp_app: :ash_json_api,
      extensions: [
        AshJsonApi.Domain
      ]

    json_api do
      log_errors?(false)

      routes do
        base_route "/posts", Post do
          base_route "/names" do
            index :read do
              route "/"
              default_fields [:name]
            end
          end
        end
      end
    end

    resources do
      resource(Post)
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

  test "derived routes have the correct format" do
    assert [%{route: "/posts/names"}] = AshJsonApi.Domain.Info.routes(Domain)
  end

  describe "index endpoint" do
    setup do
      post =
        Post
        |> Ash.Changeset.for_create(:create, %{name: "foo", content: "bar baz"})
        |> Ash.create!()

      %{post: post}
    end

    test "returns a list of posts", %{post: post} do
      Domain
      |> get("/posts", status: 200)
      |> assert_data_equals([
        %{
          "attributes" => %{
            "name" => "foo",
            "content" => "bar baz",
            "literal_calc" => "calc",
            "self_name" => "foo"
          },
          "id" => post.id,
          "links" => %{},
          "meta" => %{},
          "relationships" => %{},
          "type" => "post"
        }
      ])
    end

    test "can call a generic action" do
      Domain
      |> get("/posts/fake", status: 200)
      |> assert_data_equals([
        %{
          "attributes" => %{"content" => nil, "name" => "foo", "literal_calc" => "calc"},
          "id" => nil,
          "links" => %{},
          "meta" => %{},
          "relationships" => %{},
          "type" => "post"
        },
        %{
          "attributes" => %{"content" => nil, "name" => "bar", "literal_calc" => "calc"},
          "id" => nil,
          "links" => %{},
          "meta" => %{},
          "relationships" => %{},
          "type" => "post"
        }
      ])
    end

    test "returns a list of posts honoring route-specific default fields", %{post: post} do
      Domain
      |> get("/posts/read2", status: 200)
      |> assert_data_equals([
        %{
          "attributes" => %{
            "not_present_by_default" => nil
          },
          "id" => post.id,
          "links" => %{},
          "meta" => %{},
          "relationships" => %{},
          "type" => "post"
        }
      ])
    end

    test "returns custom metadata for the index endpoint" do
      Domain
      |> get("/posts", status: 200)
      |> assert_meta_equals(%{
        "foo" => "bar"
      })
    end

    test "returns a list of posts names only", %{post: post} do
      Domain
      |> get("/posts/names", status: 200)
      |> assert_data_equals([
        %{
          "attributes" => %{
            "name" => "foo"
          },
          "id" => post.id,
          "links" => %{},
          "meta" => %{},
          "relationships" => %{},
          "type" => "post"
        }
      ])
    end

    test "field?: false calculations can be returned when requested", %{post: post} do
      Domain
      |> get("/posts?fields=name,non_field_calc", status: 200)
      |> assert_data_equals([
        %{
          "attributes" => %{
            "name" => "foo",
            "non_field_calc" => "nf: foo"
          },
          "id" => post.id,
          "links" => %{},
          "meta" => %{},
          "relationships" => %{},
          "type" => "post"
        }
      ])
    end

    test "accepts field_inputs as query params", %{post: post} do
      Domain
      |> get(
        "/posts?field_inputs[post][name_twice][separator]=sep&fields=name,name_twice,name_tripled",
        status: 200
      )
      |> assert_data_equals([
        %{
          "attributes" => %{
            "name" => "foo",
            "name_twice" => "foosepfoo",
            "name_tripled" => "foo-foo-foo"
          },
          "id" => post.id,
          "links" => %{},
          "meta" => %{},
          "relationships" => %{},
          "type" => "post"
        }
      ])
    end
  end

  test "posts table returns empty list" do
    Domain
    |> get("/posts", status: 200)
    |> assert_data_equals([])
  end

  test "JSON Schema omits non-field calculations from response attributes" do
    schema = AshJsonApi.JsonSchema.generate([Domain])
    attributes = schema["definitions"]["post"]["properties"]["attributes"]["properties"]

    assert Map.has_key?(attributes, "name")
    refute Map.has_key?(attributes, "non_field_calc")

    assert Enum.any?(AshJsonApi.JsonSchema.sortable_fields(Post), fn field ->
             field.name == :non_field_calc
           end)
  end

  test "OpenAPI omits non-field calculations from response attributes" do
    schemas = AshJsonApi.OpenApi.schemas(Domain)
    attributes = schemas["post"].properties.attributes.properties

    assert Map.has_key?(attributes, "name")
    refute Map.has_key?(attributes, "non_field_calc")

    assert Map.has_key?(schemas["post-filter"].properties, "non_field_calc")
  end
end
