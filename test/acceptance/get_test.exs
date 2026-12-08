# SPDX-FileCopyrightText: 2019 ash_json_api contributors <https://github.com/ash-project/ash_json_api/graphs/contributors>
#
# SPDX-License-Identifier: MIT

defmodule Test.Acceptance.GetTest do
  use ExUnit.Case, async: true

  defmodule CustomError do
    use Ash.Error.Exception

    use Splode.Error,
      fields: [],
      class: :invalid

    def message(_), do: "Error: Not available"

    defimpl AshJsonApi.ToJsonApiError do
      def to_json_api_error(_error) do
        %AshJsonApi.Error{
          id: Ash.UUID.generate(),
          status_code: 409,
          code: "not_available",
          title: "not_available",
          detail: "Not available"
        }
      end
    end
  end

  defmodule CustomForbiddenError do
    use Ash.Error.Exception

    use Splode.Error,
      fields: [],
      class: :forbidden

    def message(_), do: "Error: Forbidden"

    defimpl AshJsonApi.ToJsonApiError do
      def to_json_api_error(error) do
        %AshJsonApi.Error{
          id: Ash.UUID.generate(),
          status_code: 403,
          code: "custom_forbidden",
          title: "Custom Forbidden",
          detail: Exception.message(error)
        }
      end
    end
  end

  defmodule Profile do
    use Ash.Resource,
      data_layer: :embedded

    attributes do
      attribute(:bio, :string, public?: true)
    end
  end

  defmodule Post do
    use Ash.Resource,
      data_layer: Ash.DataLayer.Ets,
      domain: Test.Acceptance.GetTest.Domain,
      primary_read_warning?: false,
      extensions: [
        AshJsonApi.Resource
      ]

    ets do
      private?(true)
    end

    json_api do
      type("post")

      routes do
        base("/posts")

        get :read do
          metadata(fn query, result, request ->
            %{
              "bar" => "baz"
            }
          end)
        end

        get(:by_name, route: "/by_name/:name")
        get(:with_error, route: "/with_error/:id")
        get(:with_forbidden_error, route: "/with_forbidden_error/:id")
        get(:fake, route: "/fake", default_fields: [:name, :profile, :tag, :name_twice])

        index(:read)
      end
    end

    actions do
      default_accept(:*)
      defaults([:create, :update, :destroy])

      read :with_error do
        prepare(fn query, _ ->
          Ash.Query.add_error(query, CustomError.exception([]))
        end)
      end

      read :with_forbidden_error do
        prepare(fn query, _ ->
          Ash.Query.add_error(query, CustomForbiddenError.exception([]))
        end)
      end

      read :read do
        primary? true
        prepare(build(load: [:name_twice]))
      end

      read :by_name do
        argument(:name, :string, allow_nil?: false)

        filter(name: arg(:name))
      end

      action :fake, :struct do
        constraints(instance_of: __MODULE__)

        run(fn _input, _ ->
          {:ok, %__MODULE__{name: "fake"}}
        end)
      end
    end

    attributes do
      uuid_primary_key(:id)
      attribute(:name, :string, public?: true)
      attribute(:tag, :string, public?: true)
      attribute(:profile, Profile, public?: true)
      attribute(:hidden, :string)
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

  describe "not_found" do
    test "returns a 404 error for a non-existent error" do
      id = Ecto.UUID.generate()

      Domain
      |> get("/posts/#{id}", status: 404)
      |> assert_has_error(%{
        "code" => "not_found",
        "detail" => "No post record found with `id: #{id}`",
        "title" => "Entity Not Found"
      })
    end
  end

  describe "custom errors" do
    test "custom errors are rendered according to `ToJsonApiError`" do
      id = Ecto.UUID.generate()

      Domain
      |> get("/posts/with_error/#{id}", status: 409)
      |> assert_has_error(%{
        "code" => "not_available",
        "detail" => "Not available",
        "title" => "not_available"
      })
    end

    test "custom forbidden errors are rendered according to `ToJsonApiError`" do
      id = Ecto.UUID.generate()

      Domain
      |> get("/posts/with_forbidden_error/#{id}", status: 403)
      |> assert_has_error(%{
        "code" => "custom_forbidden",
        "detail" => "Error: Forbidden",
        "title" => "Custom Forbidden"
      })
    end
  end

  setup do
    Application.put_env(:ash_json_api, Domain, json_api: [test_router: Router])

    :ok
  end

  describe "arguments" do
    @describetag :arguments
    setup do
      post =
        Post
        |> Ash.Changeset.for_create(:create, %{name: "foo"})
        |> Ash.Changeset.force_change_attribute(:hidden, "hidden")
        |> Ash.create!()

      %{post: post}
    end

    test "arguments can be used in routes" do
      Domain
      |> get("/posts/by_name/foo", status: 200)
      |> assert_attribute_equals("name", "foo")
    end
  end

  describe "generic actions" do
    test "generic actions can be used" do
      Domain
      |> get("/posts/fake", status: 200)
      |> assert_data_equals(%{
        "attributes" => %{
          "name" => "fake",
          "name_twice" => "fake-fake",
          "profile" => nil,
          "tag" => nil
        },
        "id" => nil,
        "links" => %{},
        "meta" => %{},
        "relationships" => %{},
        "type" => "post"
      })
    end
  end

  describe "calculations" do
    setup do
      post =
        Post
        |> Ash.Changeset.for_create(:create, %{name: "foo"})
        |> Ash.Changeset.force_change_attribute(:hidden, "hidden")
        |> Ash.create!()

      %{post: post}
    end

    test "calculation arguments are parsed out of field_inputs", %{post: post} do
      Domain
      |> get(
        "/posts/#{post.id}?fields[post]=name_twice,name_tripled&field_inputs[post][name_twice][separator]=foo&field_inputs[post][name_tripled][separator]=bar",
        status: 200
      )
      |> assert_attribute_equals("name_twice", post.name <> "foo" <> post.name)
      |> assert_attribute_equals(
        "name_tripled",
        post.name <> "bar" <> post.name <> "bar" <> post.name
      )
    end
  end

  describe "attributes" do
    @describetag :attributes
    setup do
      post =
        Post
        |> Ash.Changeset.for_create(:create, %{name: "foo", tag: "ash", profile: %{bio: "Bio"}})
        |> Ash.Changeset.force_change_attribute(:hidden, "hidden")
        |> Ash.create!()

      %{post: post}
    end

    test "string attributes are rendered properly", %{post: post} do
      Domain
      |> get("/posts/#{post.id}", status: 200)
      |> assert_meta_equals(%{
        "bar" => "baz"
      })
      |> assert_attribute_equals("name", post.name)
    end

    test "string attributes accessed with the fields param render properly", %{post: post} do
      Domain
      |> get("/posts/#{post.id}?fields[post]=tag", status: 200)
      |> assert_attribute_equals("tag", post.tag)
    end

    test "calculated fields are rendered properly in a field param", %{post: post} do
      Domain
      |> get("/posts/#{post.id}?fields[post]=name_twice")
      |> assert_attribute_equals("name_twice", post.name <> "-" <> post.name)
    end

    test "calculated fields are not rendered by default", %{post: post} do
      refute Domain
             |> get("/posts/#{post.id}")
             |> Map.fetch!(:resp_body)
             |> Map.fetch!("data")
             |> Map.fetch!("attributes")
             |> Map.has_key?("name_twice")
    end

    test "calculated fields can be sorted on", %{post: post} do
      Domain
      |> get("/posts/#{post.id}?sort=name_twice&fields=name_twice")
      |> assert_attribute_equals("name_twice", post.name <> "-" <> post.name)
    end

    test "calculated fields not loaded are skipped", %{post: post} do
      Domain
      |> get("/posts/#{post.id}")
      |> assert_attribute_missing("name_tripled")
    end

    test "calculated fields unloaded by default are loaded if specified", %{post: post} do
      Domain
      |> get("/posts/#{post.id}?fields[post]=name_tripled")
      |> assert_attribute_equals(
        "name_tripled",
        post.name <> "-" <> post.name <> "-" <> post.name
      )
    end

    @tag :attributes
    test "private attributes are not rendered in the payload", %{post: post} do
      Domain
      |> get("/posts/#{post.id}", status: 200)
      |> assert_attribute_missing("hidden")
    end

    @tag :attributes
    test "primary keys are not rendered in attributes object", %{post: post} do
      Domain
      |> get("/posts/#{post.id}", status: 200)
      |> assert_attribute_missing("id")
    end
  end
end
