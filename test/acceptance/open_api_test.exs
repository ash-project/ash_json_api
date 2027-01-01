# SPDX-FileCopyrightText: 2019 ash_json_api contributors <https://github.com/ash-project/ash_json_api/graphs/contributors>
#
# SPDX-License-Identifier: MIT

defmodule Test.Acceptance.OpenApiTest do
  use ExUnit.Case, async: true

  import Plug.Test
  alias OpenApiSpex.{OpenApi, Operation, Parameter, Reference, RequestBody, Response, Schema}

  defmodule Bio do
    use Ash.Resource,
      data_layer: :embedded

    attributes do
      attribute(:history, :string, public?: true, description: "The history of the author")
    end
  end

  defmodule Foo do
    use Ash.Resource, domain: nil, extensions: AshJsonApi.Resource

    json_api do
      type "foo"
    end

    resource do
      require_primary_key?(false)
    end

    attributes do
      attribute(:foo, :string, public?: true)
    end
  end

  defmodule Author do
    use Ash.Resource,
      domain: Test.Acceptance.OpenApiTest.Blogs,
      data_layer: Ash.DataLayer.Ets,
      extensions: [
        AshJsonApi.Resource
      ]

    resource do
      description("This is an author!")
    end

    ets do
      private?(true)
    end

    json_api do
      type("author")
      includes posts: [:tags]
      paginated_includes [:posts, [:posts, :tags]]

      routes do
        base("/authors")
        get(:read)
        index(:read, name: "listAuthors")
        index(:read, derive_filter?: false, derive_sort?: false, route: "/no_filter")
        patch(:update)
        route :post, "/say_hello/:to", :say_hello
        route :post, "/trigger_job", :trigger_job, query_params: [:job_id]
        route :post, "/trigger_job/:job_id", :trigger_job
        route :post, "/path_with_enum/:enum", :takes_enum
        route(:get, "returns_map", :returns_map)
        route(:get, "/get_foo", :get_foo, description: "Fetch a Foo wrapper.")
        post_to_relationship :posts
      end
    end

    actions do
      default_accept(:*)
      defaults([:create, :read, :update, :destroy])

      action :say_hello, :string do
        argument(:to, :string, allow_nil?: false)
        argument(:from, :string, allow_nil?: false)

        run(fn input, _ ->
          {:ok, "Hello, #{input.arguments.to}! From: #{input.arguments.from}"}
        end)
      end

      action :get_foo, :struct do
        constraints(instance_of: Foo)
        argument(:bio, :struct, allow_nil?: false, constraints: [instance_of: Bio])

        run(fn input, _ ->
          {:ok, %Foo{foo: "bar"}}
        end)
      end

      action :trigger_job do
        argument(:job_id, :string)

        run(fn _input, _ ->
          :ok
        end)
      end

      action :takes_enum do
        argument(:enum, :atom, constraints: [one_of: [:one, :two]])

        run(fn _input, _ ->
          :ok
        end)
      end

      action :returns_map, :map do
        constraints(fields: [a: [type: :integer], b: [type: :string, allow_nil?: false]])

        run(fn _input, _ ->
          {:ok, %{b: "foo"}}
        end)
      end
    end

    attributes do
      uuid_primary_key(:id, writable?: true)
      attribute(:name, :string, public?: true, description: "The name of the author")
      attribute(:bio, Bio, public?: true, description: "The bio of the author")
    end

    relationships do
      has_many(:posts, Test.Acceptance.OpenApiTest.Post,
        destination_attribute: :author_id,
        public?: true
      )
    end
  end

  defmodule AuthorNoFilter do
    use Ash.Resource,
      domain: Test.Acceptance.OpenApiTest.Blogs,
      data_layer: Ash.DataLayer.Ets,
      extensions: [
        AshJsonApi.Resource
      ]

    ets do
      private?(true)
    end

    json_api do
      type("author-no-filter")
      derive_filter? false
      derive_sort? false

      routes do
        base("/authors_no_filter")
        index(:read, name: "listAuthorsNoFilter")
      end
    end

    actions do
      default_accept(:*)
      defaults([:create, :read, :update, :destroy])
    end

    attributes do
      uuid_primary_key(:id, writable?: true)
      attribute(:name, :string, public?: true)
    end
  end

  defmodule Post do
    use Ash.Resource,
      domain: Test.Acceptance.OpenApiTest.Blogs,
      data_layer: Ash.DataLayer.Ets,
      extensions: [
        AshJsonApi.Resource
      ]

    ets do
      private?(true)
    end

    json_api do
      type("post")
      includes :tags

      routes do
        base("/posts")
        get(:read)
        index(:read)
        post(:create, relationship_arguments: [{:id, :author}])
        patch_relationship(:author)
      end
    end

    actions do
      default_accept(:*)
      defaults([:read, :destroy])

      create :create do
        primary? true
        accept([:id, :name, :hidden])
        argument(:author, :uuid)

        change(manage_relationship(:author, type: :append_and_remove))
      end

      update :update do
        primary? true
        require_atomic?(false)
        argument(:author, :map)

        change(manage_relationship(:author, type: :append_and_remove))
      end
    end

    attributes do
      uuid_primary_key(:id, writable?: true)

      attribute(:name, :string,
        allow_nil?: false,
        description: "description of attribute :name",
        public?: true
      )

      attribute(:hidden, :string, description: "description of attribute :hidden", public?: true)

      attribute(:email, :string,
        allow_nil?: true,
        public?: true,
        constraints: [
          match: "[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}"
        ]
      )
    end

    calculations do
      calculate(:name_twice, :string, concat([:name, :name], "-"), public?: true)
    end

    aggregates do
      count(:count_of_tags, :tags, public?: true)
    end

    relationships do
      belongs_to(:author, Test.Acceptance.OpenApiTest.Author, allow_nil?: false, public?: true)

      has_many(:tags, Test.Acceptance.OpenApiTest.Tag,
        destination_attribute: :post_id,
        public?: true
      )
    end
  end

  defmodule Profile do
    use Ash.Resource,
      domain: Test.Acceptance.OpenApiTest.Blogs,
      data_layer: Ash.DataLayer.Ets,
      extensions: [
        AshJsonApi.Resource
      ]

    ets do
      private?(true)
    end

    json_api do
      type("profile")

      routes do
        base("/profiles")
        get(:read, default_fields: [:bio, :name, :initials])
      end
    end

    actions do
      defaults([:read])
    end

    attributes do
      uuid_primary_key(:id, public?: true)
      attribute(:bio, :struct, public?: true, constraints: [instance_of: Bio])
      attribute(:name, :string, allow_nil?: false, public?: true)
      attribute(:handle, :string, allow_nil?: false, public?: true)
    end

    calculations do
      calculate(:initials, :string, expr(name), allow_nil?: false, public?: true)
      calculate(:display_name, :string, expr(name), allow_nil?: false, public?: true)
    end
  end

  defmodule Tag do
    use Ash.Resource,
      domain: Test.Acceptance.OpenApiTest.Blogs,
      data_layer: Ash.DataLayer.Ets,
      extensions: [
        AshJsonApi.Resource
      ]

    ets do
      private?(true)
    end

    actions do
      default_accept(:*)
      defaults([:read, :create, :update, :destroy])
    end

    attributes do
      uuid_primary_key(:id, writable?: true, public?: true)
      attribute(:name, :string, allow_nil?: false, public?: true, public?: true)
    end

    relationships do
      belongs_to(:post, Test.Acceptance.OpenApiTest.Post, allow_nil?: false, public?: true)
    end
  end

  defmodule HiddenSpecAuthor do
    use Ash.Resource,
      domain: Test.Acceptance.OpenApiTest.HiddenSpecDomain,
      data_layer: Ash.DataLayer.Ets,
      extensions: [
        AshJsonApi.Resource
      ]

    ets do
      private?(true)
    end

    json_api do
      type("hidden-spec-author")

      routes do
        base("/hidden_spec_authors")
        index(:read)
      end
    end

    actions do
      default_accept(:*)
      defaults([:read, :create])
    end

    attributes do
      uuid_primary_key(:id, writable?: true, public?: true)
      attribute(:name, :string, allow_nil?: false, public?: true)
    end
  end

  defmodule HiddenSpecPost do
    use Ash.Resource,
      domain: Test.Acceptance.OpenApiTest.HiddenSpecDomain,
      data_layer: Ash.DataLayer.Ets,
      extensions: [
        AshJsonApi.Resource
      ]

    ets do
      private?(true)
    end

    json_api do
      type("hidden-spec-post")
      includes([:visible_author, :hidden_author])
      paginated_includes([:visible_author, :hidden_author])
      default_fields([:name, :secret, :secret_calc])
      hide_fields([:secret, :secret_calc, :hidden_author])
      show_fields([:name, :secret, :secret_calc, :visible_author, :hidden_author])

      routes do
        base("/hidden_spec_posts")
        get(:read)
        index(:read)
        post(:create, relationship_arguments: [{:id, :visible_author}, {:id, :hidden_author}])
        related(:visible_author, :read)
        related(:hidden_author, :read)
      end
    end

    actions do
      default_accept(:*)
      defaults([:read])

      create :create do
        primary? true
        accept([:id, :name, :secret])
        argument(:visible_author, :uuid, allow_nil?: false)
        argument(:hidden_author, :uuid, allow_nil?: false)

        change(manage_relationship(:visible_author, type: :append_and_remove))
        change(manage_relationship(:hidden_author, type: :append_and_remove))
      end
    end

    attributes do
      uuid_primary_key(:id, writable?: true, public?: true)
      attribute(:name, :string, allow_nil?: false, public?: true)
      attribute(:secret, :string, allow_nil?: false, public?: true)
    end

    calculations do
      calculate(:secret_calc, :string, concat([:name, :name], "-"), public?: true)
    end

    relationships do
      belongs_to(:visible_author, Test.Acceptance.OpenApiTest.HiddenSpecAuthor,
        allow_nil?: false,
        public?: true
      )

      belongs_to(:hidden_author, Test.Acceptance.OpenApiTest.HiddenSpecAuthor,
        allow_nil?: false,
        public?: true
      )
    end
  end

  defmodule HiddenSpecDomain do
    use Ash.Domain,
      otp_app: :ash_json_api,
      extensions: [
        AshJsonApi.Domain
      ]

    json_api do
      log_errors?(false)
    end

    resources do
      resource(HiddenSpecAuthor)
      resource(HiddenSpecPost)
    end
  end

  defmodule Blogs do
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
      resource(Author)
      resource(Tag)
      resource(AuthorNoFilter)
      resource(Profile)
    end
  end

  def modify_open_api(spec, _conn, _opts) do
    %{spec | info: %{spec.info | title: "foobar"}}
  end

  setup do
    api_spec =
      AshJsonApi.Controllers.OpenApi.spec(%{private: %{}},
        domains: [Blogs],
        modify_open_api: {__MODULE__, :modify_open_api, []}
      )

    %{open_api_spec: api_spec}
  end

  test "spec can be fetched from the controller", %{open_api_spec: api_spec} do
    assert :get
           |> conn("/open_api")
           |> AshJsonApi.Controllers.OpenApi.call(
             domains: [Blogs],
             modify_open_api: {__MODULE__, :modify_open_api, []}
           )
           |> sent_resp()
           |> elem(2)
           |> Jason.decode!()
           |> Kernel.==(Jason.decode!(Jason.encode!(api_spec)))
  end

  test "modify option is honored", %{open_api_spec: api_spec} do
    assert api_spec.info.title == "foobar"
  end

  test "errors response schema wraps errors array in an object", %{open_api_spec: api_spec} do
    assert %Response{
             description: "General Error",
             content: %{
               "application/vnd.api+json" => %OpenApiSpex.MediaType{
                 schema: %Schema{
                   type: :object,
                   required: [:errors],
                   properties: %{
                     errors: %Reference{"$ref": "#/components/schemas/errors"},
                     jsonapi: %Schema{type: :object}
                   }
                 }
               }
             }
           } = api_spec.components.responses["errors"]
  end

  test "response documents describe their top-level links and jsonapi members", %{
    open_api_spec: api_spec
  } do
    for {path, method, status} <- [
          {"/posts", :get, 200},
          {"/posts/{id}", :get, 200},
          {"/posts", :post, 201}
        ] do
      operation = Map.fetch!(api_spec.paths[path], method)
      response = operation.responses[status]
      schema = response.content["application/vnd.api+json"].schema

      assert %Schema{
               type: :object,
               additionalProperties: %Schema{type: :string, nullable: true}
             } = schema.properties.links

      assert %Schema{type: :object} = schema.properties.jsonapi
    end
  end

  test "resources without a json_api are not included in the schema", %{open_api_spec: api_spec} do
    schema_keys = api_spec.components.schemas |> Map.keys()
    assert "tags" not in schema_keys
    # an untyped resource reachable through a public relationship (Post.tags)
    # must not be swept in under a nil type
    refute nil in schema_keys
    refute "" in schema_keys
  end

  test "resource descriptions are used in the generated specification if provided", %{
    open_api_spec: api_spec
  } do
    # The default description
    post = api_spec.components.schemas["post"]
    assert post.description == "A \"Resource object\" representing a post"

    # A custom description read from the resource
    author = api_spec.components.schemas["author"]
    assert author.description == "This is an author!"
  end

  test "hide_fields hides fields from the generated OpenAPI specification" do
    api_spec =
      AshJsonApi.Controllers.OpenApi.spec(%{private: %{}},
        domains: [HiddenSpecDomain]
      )

    schema = api_spec.components.schemas["hidden-spec-post"]
    attributes = schema.properties.attributes.properties
    relationships = schema.properties.relationships.properties

    assert Map.has_key?(attributes, "name")
    refute Map.has_key?(attributes, "secret")
    refute Map.has_key?(attributes, "secret_calc")

    assert Map.has_key?(relationships, :visible_author)
    refute Map.has_key?(relationships, :hidden_author)

    filter_schema = api_spec.components.schemas["hidden-spec-post-filter"]
    assert Map.has_key?(filter_schema.properties, "name")
    assert Map.has_key?(filter_schema.properties, :visible_author)
    refute Map.has_key?(filter_schema.properties, "secret")
    refute Map.has_key?(filter_schema.properties, "secret_calc")
    refute Map.has_key?(filter_schema.properties, :hidden_author)
    refute Map.has_key?(api_spec.components.schemas, "hidden-spec-post-filter-secret")
    refute Map.has_key?(api_spec.components.schemas, "hidden-spec-post-filter-secret_calc")

    operation = api_spec.paths["/hidden_spec_posts"].get

    sort = Enum.find(operation.parameters, &(&1.name == "sort"))
    assert sort.schema.pattern =~ "name"
    refute sort.schema.pattern =~ "secret"

    fields = Enum.find(operation.parameters, &(&1.name == "fields"))
    assert fields.schema.example == %{"hidden-spec-post" => "name"}

    include = Enum.find(operation.parameters, &(&1.name == "include"))
    assert include.schema.pattern =~ "visible_author"
    refute include.schema.pattern =~ "hidden_author"

    included_page = Enum.find(operation.parameters, &(&1.name == "included_page"))
    assert included_page.description =~ "visible_author"
    refute included_page.description =~ "hidden_author"

    refute Map.has_key?(api_spec.paths, "/hidden_spec_posts/{id}/hidden_author")
    assert Map.has_key?(api_spec.paths, "/hidden_spec_posts/{id}/visible_author")

    create_schema =
      api_spec.paths["/hidden_spec_posts"].post.requestBody.content["application/vnd.api+json"].schema

    create_attributes = create_schema.properties.data.properties.attributes
    create_relationships = create_schema.properties.data.properties.relationships

    assert Map.has_key?(create_attributes.properties, "name")
    refute Map.has_key?(create_attributes.properties, "secret")
    refute "secret" in create_attributes.required

    assert Map.has_key?(create_relationships.properties, "visible_author")
    refute Map.has_key?(create_relationships.properties, "hidden_author")
    assert "visible_author" in create_relationships.required
    refute "hidden_author" in create_relationships.required
  end

  test "API routes are mapped to OpenAPI Operations", %{open_api_spec: %OpenApi{} = api_spec} do
    assert map_size(api_spec.paths) == 15

    assert %{"/authors" => _, "/authors/{id}" => _, "/posts" => _, "/posts/{id}" => _} =
             api_spec.paths

    assert %Operation{} = api_spec.paths["/authors"].get
    assert %Operation{} = api_spec.paths["/authors/{id}"].get
    assert %Operation{} = api_spec.paths["/authors/{id}"].patch
    assert nil == api_spec.paths["/authors"].post

    assert %Operation{} = api_spec.paths["/posts"].get
    assert %Operation{} = api_spec.paths["/posts/{id}"].get
    assert %Operation{} = api_spec.paths["/posts"].post
    assert nil == api_spec.paths["/posts/{id}"].patch
  end

  test "generic routes have properly specified returns", %{open_api_spec: %OpenApi{} = api_spec} do
    assert generic_action_schema = api_spec.paths["/authors/say_hello/{to}"].post

    assert [
             %Parameter{
               name: "to",
               in: :path,
               schema: %Schema{type: :string}
             }
           ] = generic_action_schema.parameters

    assert generic_action_schema.requestBody.content["application/vnd.api+json"].schema.properties.data ==
             %Schema{
               type: :object,
               required: ["from"],
               properties: %{"from" => %Schema{type: :string}},
               additionalProperties: false
             }

    assert generic_action_schema.responses[201].content["application/vnd.api+json"].schema ==
             %Schema{type: :string}
  end

  test "custom GET actions have no request body", %{
    open_api_spec: %OpenApi{} = api_spec
  } do
    # Custom GET action without arguments should have no request body
    assert returns_map_schema = api_spec.paths["/authors/returns_map"].get
    refute returns_map_schema.requestBody

    # Custom GET action with arguments should also have no request body
    assert get_foo_schema = api_spec.paths["/authors/get_foo"].get
    refute get_foo_schema.requestBody
  end

  test "generic routes have properly specified returns in the case of maps", %{
    open_api_spec: %OpenApi{} = api_spec
  } do
    assert generic_action_schema = api_spec.paths["/authors/returns_map"].get

    assert [] = generic_action_schema.parameters

    refute generic_action_schema.requestBody

    assert generic_action_schema.responses[200].content["application/vnd.api+json"].schema ==
             %Schema{
               type: :object,
               required: [:b],
               properties: %{
                 a: %{"anyOf" => [%Schema{type: :integer}, %{"type" => "null"}]},
                 b: %Schema{type: :string}
               },
               additionalProperties: false
             }
  end

  test "generic routes have properly specified returns in the case of structs", %{
    open_api_spec: %OpenApi{} = api_spec
  } do
    assert generic_action_schema = api_spec.paths["/authors/get_foo"].get

    assert [%{name: "bio", in: :query, required: true}] = generic_action_schema.parameters

    # Custom GET actions should not have a request body as per the fix
    refute generic_action_schema.requestBody

    # Now Foo is treated as a schema with JSON API type, so it gets referenced
    assert generic_action_schema.responses[200].content["application/vnd.api+json"].schema ==
             %{"$ref" => "#/components/schemas/foo-type"}
  end

  test "generic routes can omit returns, getting a `success/failure` response", %{
    open_api_spec: %OpenApi{} = api_spec
  } do
    assert generic_action_schema = api_spec.paths["/authors/trigger_job"].post

    assert generic_action_schema.parameters == [
             %Parameter{
               name: "job_id",
               in: :query,
               required: false,
               schema: %Schema{type: :string},
               style: :form
             }
           ]

    assert generic_action_schema = api_spec.paths["/authors/trigger_job/{job_id}"].post

    assert generic_action_schema.parameters == [
             %Parameter{
               name: "job_id",
               in: :path,
               required: true,
               style: :form,
               schema: %Schema{type: :string}
             }
           ]

    refute generic_action_schema.requestBody

    assert generic_action_schema.responses[201].content["application/vnd.api+json"].schema ==
             %Schema{
               type: :object,
               properties: %{success: %Schema{enum: [true]}},
               required: [:success],
               additionalProperties: false
             }
  end

  test "generic route paths have enums", %{
    open_api_spec: %OpenApi{} = api_spec
  } do
    assert generic_action_schema = api_spec.paths["/authors/path_with_enum/{enum}"].post

    assert generic_action_schema.parameters == [
             %Parameter{
               name: "enum",
               in: :path,
               required: true,
               schema: %OpenApiSpex.Schema{enum: ["one", "two"], type: :string},
               style: :form
             }
           ]
  end

  test "API routes use `name` as operationId", %{
    open_api_spec: %OpenApi{} = api_spec
  } do
    assert %Operation{operationId: "listAuthors"} = api_spec.paths["/authors"].get
    assert %Operation{operationId: nil} = api_spec.paths["/authors/{id}"].get
  end

  test "API routes use `name` in default descriptions", %{
    open_api_spec: %OpenApi{} = api_spec
  } do
    assert %Operation{description: "listAuthors operation on author resource"} =
             api_spec.paths["/authors"].get

    assert %Operation{description: "/authors/:id operation on author resource"} =
             api_spec.paths["/authors/{id}"].get
  end

  test "Route-level description overrides action description", %{
    open_api_spec: %OpenApi{} = api_spec
  } do
    assert %Operation{description: "Fetch a Foo wrapper."} =
             api_spec.paths["/authors/get_foo"].get
  end

  describe "Index route" do
    test "filter parameter uses :deepObject type by default", %{
      open_api_spec: %OpenApi{} = api_spec
    } do
      %Operation{} = operation = api_spec.paths["/posts"].get
      %Parameter{} = filter = operation.parameters |> Enum.find(&(&1.name == "filter"))
      assert api_spec.components.schemas["author-filter-name"].properties[:contains]
      assert filter.in == :query
      assert filter.required == false
      assert filter.style == :deepObject
      assert %Reference{"$ref": "#/components/schemas/post-filter"} = filter.schema
      assert schema = api_spec.components.schemas["post-filter"]

      assert schema == %Schema{
               type: :deepObject,
               description: "Filters the query to results matching the given filter object",
               properties: %{
                 :author => %Reference{"$ref": "#/components/schemas/author-filter"},
                 "author_id" => %Reference{
                   "$ref": "#/components/schemas/post-filter-author_id"
                 },
                 "count_of_tags" => %Reference{
                   "$ref": "#/components/schemas/post-filter-count_of_tags"
                 },
                 "email" => %Reference{"$ref": "#/components/schemas/post-filter-email"},
                 "hidden" => %Reference{"$ref": "#/components/schemas/post-filter-hidden"},
                 "id" => %Reference{"$ref": "#/components/schemas/post-filter-id"},
                 "name" => %Reference{"$ref": "#/components/schemas/post-filter-name"},
                 :and => %Schema{
                   type: :array,
                   items: %Reference{
                     "$ref": "#/components/schemas/post-filter"
                   },
                   uniqueItems: true
                 },
                 :or => %Schema{
                   type: :array,
                   items: %Reference{
                     "$ref": "#/components/schemas/post-filter"
                   },
                   uniqueItems: true
                 },
                 "name_twice" => %Reference{
                   "$ref": "#/components/schemas/post-filter-name_twice"
                 },
                 :not => %Reference{"$ref": "#/components/schemas/post-filter"}
               },
               additionalProperties: false,
               example: ""
             }

      %Operation{} = operation = api_spec.paths["/authors/no_filter"].get
      refute Enum.any?(operation.parameters, &(&1.name == "filter"))

      %Operation{} = operation = api_spec.paths["/authors_no_filter"].get
      refute Enum.any?(operation.parameters, &(&1.name == "filter"))
    end

    test "filter schema type uses :object when use_deep_object_for_filter_type? config is false" do
      original_value = Application.get_env(:ash_json_api, :use_deep_object_for_filter_type?)
      Application.put_env(:ash_json_api, :use_deep_object_for_filter_type?, false)

      try do
        api_spec =
          AshJsonApi.Controllers.OpenApi.spec(%{private: %{}},
            domains: [Blogs]
          )

        assert schema = api_spec.components.schemas["post-filter"]
        assert schema.type == :object
      after
        if original_value == nil do
          Application.delete_env(:ash_json_api, :use_deep_object_for_filter_type?)
        else
          Application.put_env(:ash_json_api, :use_deep_object_for_filter_type?, original_value)
        end
      end
    end

    test "sort parameter", %{open_api_spec: %OpenApi{} = api_spec} do
      %Operation{} = operation = api_spec.paths["/posts"].get
      %Parameter{} = sort = operation.parameters |> Enum.find(&(&1.name == "sort"))
      assert sort.in == :query
      assert sort.required == false
      assert sort.style == :form
      assert !sort.explode
      %Schema{} = schema = sort.schema
      assert schema.type == :string

      assert schema.pattern ==
               "^(id|-id|\\+\\+id|--id|name|-name|\\+\\+name|--name|hidden|-hidden|\\+\\+hidden|--hidden|email|-email|\\+\\+email|--email|author_id|-author_id|\\+\\+author_id|--author_id|name_twice|-name_twice|\\+\\+name_twice|--name_twice|count_of_tags|-count_of_tags|\\+\\+count_of_tags|--count_of_tags)(,(id|-id|\\+\\+id|--id|name|-name|\\+\\+name|--name|hidden|-hidden|\\+\\+hidden|--hidden|email|-email|\\+\\+email|--email|author_id|-author_id|\\+\\+author_id|--author_id|name_twice|-name_twice|\\+\\+name_twice|--name_twice|count_of_tags|-count_of_tags|\\+\\+count_of_tags|--count_of_tags))*$"

      %Operation{} = operation = api_spec.paths["/authors/no_filter"].get
      refute Enum.any?(operation.parameters, &(&1.name == "sort"))
    end

    test "a resource with derive_sort? false documents no sort parameter",
         %{open_api_spec: %OpenApi{} = api_spec} do
      refute AshJsonApi.Resource.Info.derive_sort?(AuthorNoFilter)

      %Operation{} = operation = api_spec.paths["/authors_no_filter"].get
      refute Enum.any?(operation.parameters, &(&1.name == "sort"))
    end

    test "page parameter", %{open_api_spec: %OpenApi{} = api_spec} do
      %Operation{} = operation = api_spec.paths["/posts"].get
      %Parameter{} = page = operation.parameters |> Enum.find(&(&1.name == "page"))
      assert page.in == :query
      assert page.required == false
      assert page.style == :deepObject
      %Schema{} = schema = page.schema

      assert schema.properties == %{
               count: %Schema{type: :boolean, default: false},
               limit: %Schema{minimum: 1, type: :integer},
               offset: %Schema{minimum: 0, type: :integer},
               after: %Schema{type: :string},
               before: %Schema{type: :string}
             }
    end

    test "include parameter", %{open_api_spec: %OpenApi{} = api_spec} do
      %Operation{} = operation = api_spec.paths["/posts"].get

      %Parameter{} =
        include = operation.parameters |> Enum.find(&(&1.name == "include"))

      assert include.in == :query
      assert include.required == false
      assert include.style == :form
      assert include.explode == false
      %Schema{} = schema = include.schema
      assert schema.type == :string
      assert schema.pattern == "^(tags)(,(tags))*$"
    end

    test "included_page parameter is present when resource has paginated_includes", %{
      open_api_spec: %OpenApi{} = api_spec
    } do
      %Operation{} = operation = api_spec.paths["/authors/{id}"].get

      %Parameter{} =
        included_page = operation.parameters |> Enum.find(&(&1.name == "included_page"))

      assert included_page.in == :query
      assert included_page.required == false
      assert included_page.style == :deepObject
      %Schema{} = schema = included_page.schema
      assert schema.type == :object
      assert schema.additionalProperties == true
      assert included_page.description =~ "Paginates included relationships"
      assert included_page.description =~ "posts"
      assert included_page.description =~ "posts.tags"
    end

    test "included_page parameter is not present when resource has no paginated_includes", %{
      open_api_spec: %OpenApi{} = api_spec
    } do
      %Operation{} = operation = api_spec.paths["/posts"].get

      refute Enum.any?(operation.parameters, &(&1.name == "included_page"))
    end

    test "included_page parameter is present on index endpoint when resource has paginated_includes",
         %{
           open_api_spec: %OpenApi{} = api_spec
         } do
      %Operation{} = operation = api_spec.paths["/authors"].get

      %Parameter{} =
        included_page = operation.parameters |> Enum.find(&(&1.name == "included_page"))

      assert included_page.in == :query
      assert included_page.required == false
      assert included_page.style == :deepObject
      %Schema{} = schema = included_page.schema
      assert schema.type == :object
      assert schema.additionalProperties == true

      # Verify the description mentions the available paginated relationships
      assert included_page.description =~ "Paginates included relationships"
      assert included_page.description =~ "posts"
      assert included_page.description =~ "posts.tags"
    end

    test "fields parameter", %{open_api_spec: %OpenApi{} = api_spec} do
      %Operation{} = operation = api_spec.paths["/posts"].get
      %Parameter{} = fields = operation.parameters |> Enum.find(&(&1.name == "fields"))
      assert fields.in == :query
      assert fields.required == false
      assert fields.style == :deepObject
      %Schema{} = schema = fields.schema
      assert schema.type == :object
      assert schema.additionalProperties
      assert schema.properties["post"].type == :string
      assert schema.properties["post"].description =~ "field names for post"
    end

    test "Has no request body", %{open_api_spec: %OpenApi{} = api_spec} do
      %Operation{} = operation = api_spec.paths["/posts"].get
      refute operation.requestBody
    end

    test "embedded attribute types are expanded", %{open_api_spec: %OpenApi{} = api_spec} do
      %Operation{} = operation = api_spec.paths["/authors"].get
      response = operation.responses[200]
      schema = response.content["application/vnd.api+json"].schema
      assert schema.type == :object
      assert schema.properties.data.type == :array
      assert schema.properties.data.uniqueItems == true
      assert schema.properties.data.items."$ref" == "#/components/schemas/author"

      assert api_spec.components.schemas["author"] ==
               %Schema{
                 required: [:type, :id],
                 type: :object,
                 properties: %{
                   attributes: %Schema{
                     required: [],
                     type: :object,
                     properties: %{
                       "name" => %{
                         "anyOf" => [
                           %Schema{
                             type: :string,
                             nullable: true
                           },
                           %{"type" => "null"}
                         ],
                         "description" => "The name of the author. Field included by default."
                       },
                       "bio" => %{
                         "anyOf" => [
                           %Schema{
                             required: [],
                             type: :object,
                             properties: %{
                               "history" => %{
                                 "anyOf" => [
                                   %Schema{
                                     type: :string,
                                     nullable: true
                                   },
                                   %{"type" => "null"}
                                 ],
                                 "description" =>
                                   "The history of the author. Field included by default."
                               }
                             },
                             nullable: true,
                             additionalProperties: false
                           },
                           %{"type" => "null"}
                         ],
                         "description" => "The bio of the author. Field included by default."
                       }
                     },
                     additionalProperties: false,
                     description: "An attributes object for a author"
                   },
                   id: %{type: :string},
                   meta: %Schema{
                     type: :object,
                     additionalProperties: true
                   },
                   type: %Schema{type: :string},
                   relationships: %Schema{
                     type: :object,
                     properties: %{
                       posts: %Schema{
                         properties: %{
                           data: %Schema{
                             uniqueItems: true,
                             type: :array,
                             items: %{
                               type: :object,
                               description: "Resource identifiers for posts",
                               required: [:type, :id],
                               properties: %{
                                 id: %Schema{type: :string},
                                 meta: %Schema{
                                   type: :object,
                                   additionalProperties: true
                                 },
                                 type: %Schema{type: :string}
                               },
                               additionalProperties: false
                             },
                             description: "Relationship data for posts"
                           }
                         }
                       }
                     },
                     additionalProperties: false,
                     description: "A relationships object for a author"
                   }
                 },
                 additionalProperties: false,
                 description: "This is an author!"
               }
    end

    test "Response body schema", %{open_api_spec: %OpenApi{} = api_spec} do
      %Operation{} = operation = api_spec.paths["/posts"].get
      response = operation.responses[200]
      schema = response.content["application/vnd.api+json"].schema
      assert schema.type == :object
      assert schema.properties.data.type == :array
      assert schema.properties.data.uniqueItems == true
      assert schema.properties.data.items."$ref" == "#/components/schemas/post"

      assert api_spec.components.schemas["post"] == %Schema{
               required: [:type, :id],
               type: :object,
               properties: %{
                 attributes: %Schema{
                   required: ["name", "author_id"],
                   type: :object,
                   properties: %{
                     "hidden" => %{
                       "anyOf" => [
                         %Schema{
                           type: :string,
                           nullable: true
                         },
                         %{"type" => "null"}
                       ],
                       "description" =>
                         "description of attribute :hidden. Field included by default."
                     },
                     "name" => %Schema{
                       type: :string,
                       description: "description of attribute :name. Field included by default."
                     },
                     "name_twice" => %{
                       "anyOf" => [
                         %Schema{type: :string, nullable: true},
                         %{"type" => "null"}
                       ]
                     },
                     "author_id" => %Schema{
                       type: :string,
                       description: "Field included by default.",
                       format: "uuid"
                     },
                     "email" => %{
                       "anyOf" => [
                         %Schema{
                           type: :string,
                           nullable: true
                         },
                         %{"type" => "null"}
                       ],
                       "description" => "Field included by default."
                     },
                     "count_of_tags" => %Schema{type: :integer}
                   },
                   additionalProperties: false,
                   description: "An attributes object for a post"
                 },
                 id: %{type: :string},
                 meta: %Schema{
                   type: :object,
                   additionalProperties: true
                 },
                 type: %Schema{type: :string},
                 relationships: %Schema{
                   type: :object,
                   properties: %{
                     author: %Schema{
                       properties: %{
                         data: %Schema{
                           required: [:type, :id],
                           type: :object,
                           properties: %{
                             id: %Schema{type: :string},
                             meta: %Schema{
                               type: :object,
                               additionalProperties: true
                             },
                             type: %Schema{type: :string}
                           },
                           additionalProperties: false,
                           description: "An identifier for author",
                           nullable: true
                         }
                       }
                     }
                   },
                   additionalProperties: false,
                   description: "A relationships object for a post"
                 }
               },
               additionalProperties: false,
               description: "A \"Resource object\" representing a post"
             }
    end
  end

  describe "Get route" do
    test "a route with default_fields describes its resource inline, struct attributes included",
         %{open_api_spec: %OpenApi{} = api_spec} do
      %Operation{} = operation = api_spec.paths["/profiles/{id}"].get
      %Response{} = response = operation.responses[200]
      schema = response.content["application/vnd.api+json"].schema

      assert %{"bio" => _} = schema.properties.data.properties.attributes.properties
    end

    test "a route with default_fields requires only the non-nil fields it returns by default",
         %{open_api_spec: %OpenApi{} = api_spec} do
      %Operation{} = operation = api_spec.paths["/profiles/{id}"].get
      %Response{} = response = operation.responses[200]
      schema = response.content["application/vnd.api+json"].schema
      attributes = schema.properties.data.properties.attributes

      assert Enum.sort(attributes.required) == ["initials", "name"]

      # Absent unless requested with `fields[profile]`, but never null.
      for key <- ["handle", "display_name", "initials"] do
        assert %Schema{type: :string, nullable: nil} = attributes.properties[key]
      end
    end

    test "the component schema requires the non-nil attributes returned by default",
         %{open_api_spec: %OpenApi{} = api_spec} do
      attributes = api_spec.components.schemas["profile"].properties.attributes

      assert Enum.sort(attributes.required) == ["handle", "name"]

      # Calculations are only present when requested, but are never null.
      for key <- ["display_name", "initials"] do
        assert %Schema{type: :string, nullable: nil} = attributes.properties[key]
      end
    end

    test "id parameter", %{open_api_spec: %OpenApi{} = api_spec} do
      %Operation{} = operation = api_spec.paths["/posts/{id}"].get
      %Parameter{} = filter = operation.parameters |> Enum.find(&(&1.name == "id"))
      assert filter.in == :path
      assert filter.required == true
      assert filter.style == :form
      %Schema{} = schema = filter.schema
      assert schema.type == :string
    end

    test "include parameter", %{open_api_spec: %OpenApi{} = api_spec} do
      %Operation{} = operation = api_spec.paths["/posts/{id}"].get

      %Parameter{} =
        include = operation.parameters |> Enum.find(&(&1.name == "include"))

      assert include.in == :query
      assert include.required == false
      assert include.style == :form
      %Schema{} = schema = include.schema
      assert schema.type == :string
    end

    test "fields parameter", %{open_api_spec: %OpenApi{} = api_spec} do
      %Operation{} = operation = api_spec.paths["/posts/{id}"].get
      %Parameter{} = fields = operation.parameters |> Enum.find(&(&1.name == "fields"))
      assert fields.in == :query
      assert fields.required == false
      assert fields.style == :deepObject
      %Schema{} = schema = fields.schema
      assert schema.type == :object
      assert schema.additionalProperties
      assert schema.properties["post"].type == :string
      assert schema.properties["post"].description =~ "field names for post"
    end

    test "Has no request body", %{open_api_spec: %OpenApi{} = api_spec} do
      %Operation{} = operation = api_spec.paths["/posts/{id}"].get
      refute operation.requestBody
    end

    test "Response body schema", %{open_api_spec: %OpenApi{} = api_spec} do
      %Operation{} = operation = api_spec.paths["/posts/{id}"].get
      response = operation.responses[200]
      schema = response.content["application/vnd.api+json"].schema
      assert schema.properties.data."$ref" == "#/components/schemas/post"
      assert schema.properties.included.type == :array
      assert schema.properties.included.items.oneOf == []
    end

    test "Response body schema with includes", %{open_api_spec: %OpenApi{} = api_spec} do
      %Operation{} = operation = api_spec.paths["/authors/{id}"].get
      response = operation.responses[200]
      schema = response.content["application/vnd.api+json"].schema
      assert schema.properties.data."$ref" == "#/components/schemas/author"

      assert schema.properties.included.items.oneOf == [
               %Reference{"$ref": "#/components/schemas/post"}
             ]
    end
  end

  describe "Create route" do
    test "include parameter", %{open_api_spec: %OpenApi{} = api_spec} do
      %Operation{} = operation = api_spec.paths["/posts"].post

      %Parameter{} =
        include = operation.parameters |> Enum.find(&(&1.name == "include"))

      assert include.in == :query
      assert include.required == false
      assert include.style == :form
      assert include.explode == false
      %Schema{} = schema = include.schema
      assert schema.type == :string
    end

    test "fields parameter", %{open_api_spec: %OpenApi{} = api_spec} do
      %Operation{} = operation = api_spec.paths["/posts"].post
      %Parameter{} = fields = operation.parameters |> Enum.find(&(&1.name == "fields"))
      assert fields.in == :query
      assert fields.required == false
      assert fields.style == :deepObject
      %Schema{} = schema = fields.schema
      assert schema.type == :object
      assert schema.additionalProperties
      assert schema.properties["post"].type == :string
      assert schema.properties["post"].description =~ "field names for post"
    end

    test "does not include included_page parameter", %{open_api_spec: %OpenApi{} = api_spec} do
      %Operation{} = operation = api_spec.paths["/posts"].post

      # POST routes should NOT have included_page parameter
      included_page = operation.parameters |> Enum.find(&(&1.name == "included_page"))
      assert included_page == nil
    end

    test "Request body schema", %{open_api_spec: %OpenApi{} = api_spec} do
      %Operation{} = operation = api_spec.paths["/posts"].post
      %RequestBody{} = body = operation.requestBody
      schema = body.content["application/vnd.api+json"].schema
      assert schema.properties.data.type == :object
      assert schema.properties.data.properties.attributes.required == ["name"]
      assert schema.properties.data.properties.attributes.type == :object
    end

    test "a to-one relationship route takes a single resource identifier", %{
      open_api_spec: %OpenApi{} = api_spec
    } do
      %Operation{} = operation = api_spec.paths["/posts/{id}/relationships/author"].patch
      %RequestBody{} = body = operation.requestBody
      data = body.content["application/vnd.api+json"].schema.properties.data

      assert data.type == :object
      assert data.nullable
      assert data.required == [:id, :type]
    end

    test "Response body schema", %{open_api_spec: %OpenApi{} = api_spec} do
      %Operation{} = operation = api_spec.paths["/posts"].post
      response = operation.responses[201]
      schema = response.content["application/vnd.api+json"].schema
      assert schema.properties.data."$ref" == "#/components/schemas/post"
    end
  end
end
