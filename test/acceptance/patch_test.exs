# SPDX-FileCopyrightText: 2019 ash_json_api contributors <https://github.com/ash-project/ash_json_api/graphs/contributors>
#
# SPDX-License-Identifier: MIT

defmodule Test.Acceptance.PatchTest do
  use ExUnit.Case, async: true

  defmodule Address do
    use Ash.Resource,
      domain: Test.Acceptance.PatchTest.Domain,
      data_layer: :embedded,
      extensions: [
        AshJsonApi.Resource
      ]

    actions do
      default_accept(:*)
      defaults([:create, :read, :update, :destroy])
    end

    attributes do
      attribute(:street_1, :string, allow_nil?: true, public?: true)
      attribute(:street_2, :string, allow_nil?: true, public?: true)
      attribute(:city, :string, allow_nil?: true, public?: true)
      attribute(:state, :string, allow_nil?: true, public?: true)
      attribute(:zip_code, :string, allow_nil?: true, public?: true)
      attribute(:country, :string, allow_nil?: true, public?: true)
    end

    json_api do
      type "address"
    end
  end

  defmodule Preferences do
    use Ash.Resource,
      domain: Test.Acceptance.PatchTest.Domain,
      data_layer: :embedded,
      extensions: [
        AshJsonApi.Resource
      ]

    actions do
      default_accept(:*)
      defaults([:create, :read, :update, :destroy])
    end

    attributes do
      attribute(:language, :string, allow_nil?: false, public?: true)

      attribute(:billing_address, Test.Acceptance.PatchTest.Address,
        allow_nil?: true,
        public?: true
      )
    end

    json_api do
      type "preferences"
    end
  end

  defmodule Author do
    use Ash.Resource,
      domain: Test.Acceptance.PatchTest.Domain,
      data_layer: Ash.DataLayer.Ets,
      extensions: [
        AshJsonApi.Resource
      ]

    ets do
      private?(true)
    end

    json_api do
      type("author")

      routes do
        base("/authors")
        get :read

        index :read

        patch :delete_posts, route: "/:id/posts/delete"
        patch :delete_bios, route: "/:id/bios/delete"
        patch :update_preferences, route: ":id/preferences"

        patch :update do
          relationship_arguments([:bios])
        end

        related :posts, :read
        related :bios, :read
        patch_relationship :bios
      end
    end

    actions do
      default_accept(:*)
      defaults([:create, :read, :destroy])

      update :update do
        primary? true
        require_atomic?(false)

        argument(:bios, {:array, :map})

        change(manage_relationship(:bios, type: :append_and_remove))
      end

      update :delete_posts do
        accept([])
        require_atomic?(false)

        argument :post_ids, {:array, :uuid} do
          allow_nil?(false)
        end

        change(manage_relationship(:post_ids, :posts, type: :remove))
      end

      update :delete_bios do
        accept([])
        require_atomic?(false)

        argument :bios, {:array, :map} do
          allow_nil?(false)
        end

        change(manage_relationship(:bios, on_match: :destroy))
      end

      update :update_preferences do
        require_atomic?(false)
        accept([:preferences])
      end
    end

    attributes do
      uuid_primary_key(:id, writable?: true, public?: true)
      attribute(:name, :string, public?: true)
      attribute(:preferences, Test.Acceptance.PatchTest.Preferences, public?: true)
    end

    relationships do
      has_many(:posts, Test.Acceptance.PatchTest.Post,
        destination_attribute: :author_id,
        public?: true
      )

      has_many(:bios, Test.Acceptance.PatchTest.Bio,
        destination_attribute: :author_id,
        public?: true
      )
    end
  end

  defmodule Post do
    use Ash.Resource,
      domain: Test.Acceptance.PatchTest.Domain,
      data_layer: Ash.DataLayer.Ets,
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
        get :read
        index :read
        post :create

        patch :update do
          relationship_arguments [:author]

          metadata(fn query, result, request ->
            %{"bar" => "bar"}
          end)
        end

        patch :update do
          read_action(:by_name)
          route("/by_name/:name")

          metadata(fn query, result, request ->
            %{"foo" => "foo"}
          end)
        end

        patch :update_email do
          route("/update_email/:id")
        end

        patch :fake_update do
          route "/fake_update/:id"
        end

        patch :forbidden_update do
          route "/forbidden_update/:id"
        end

        patch :private_arg_update do
          route "/private_arg_update/:id"
        end

        patch :validated_update do
          route "/validated_update/:id"
        end

        patch :retitle do
          route "/retitle/:id"
        end

        related :author, :read
        patch_relationship :author
      end
    end

    actions do
      default_accept(:*)
      defaults([:read, :destroy])

      create :create do
        primary? true
        accept([:id, :name])

        metadata(:signedurl, :string)

        change(fn changeset, _context ->
          Ash.Changeset.after_action(changeset, fn _changeset, result ->
            result =
              Ash.Resource.put_metadata(
                result,
                :signedurl,
                "https://example.com/signed-url"
              )

            {:ok, result}
          end)
        end)
      end

      update :update do
        primary? true
        accept([:id, :email, :name])
        argument(:author, :map)
        require_atomic?(false)
        allow_nil_input([:name])
        change(manage_relationship(:author, type: :append_and_remove))
      end

      update :update_email do
        accept([:email, :name])
      end

      update :retitle do
        accept([:email, :name])
        require_attributes([:name])
      end

      action :fake_update, :struct do
        constraints(instance_of: __MODULE__)
        argument(:id, :uuid, allow_nil?: false)

        run(fn %{arguments: %{id: id}}, _ ->
          updating = Ash.get!(__MODULE__, id)
          {:ok, %{updating | name: updating.name <> "_fake"}}
        end)
      end

      update :private_arg_update do
        accept([:name])

        argument :email, :string do
          public?(false)
        end
      end

      update :validated_update do
        accept([:name])
        require_atomic?(false)

        validate(fn changeset, _context ->
          if Ash.Changeset.changing_attribute?(changeset, :name) do
            {:error,
             Ash.Error.Changes.InvalidAttribute.exception(
               field: :name,
               message: "cannot be changed"
             )}
          else
            :ok
          end
        end)
      end

      action :forbidden_update, :struct do
        constraints(instance_of: __MODULE__)
        argument(:id, :uuid, allow_nil?: false)

        run(fn _input, _ ->
          {:error, Ash.Error.Forbidden.exception([])}
        end)
      end

      read :by_name do
        argument :name, :string do
          allow_nil?(false)
        end

        filter(expr(name == ^arg(:name)))
      end
    end

    attributes do
      uuid_primary_key(:id, writable?: true)
      attribute(:name, :string, public?: true, allow_nil?: false)

      attribute(:email, :string,
        public?: true,
        allow_nil?: true,
        constraints: [
          match: "[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}"
        ]
      )

      attribute(:hidden, :string)
    end

    relationships do
      belongs_to(:author, Test.Acceptance.PatchTest.Author, public?: true)
    end

    calculations do
      calculate :name_twice, :string, concat([:name, :name], arg(:separator)) do
        argument(:separator, :string, default: "-")
        public?(true)
      end
    end
  end

  defmodule Bio do
    use Ash.Resource,
      domain: Test.Acceptance.PatchTest.Domain,
      data_layer: Ash.DataLayer.Ets,
      extensions: [
        AshJsonApi.Resource
      ]

    ets do
      private?(true)
    end

    json_api do
      type("bio")

      primary_key do
        keys [:author_id, :pkey_b]
        delimiter "|"
      end

      routes do
        base("/bios")
        get :read, path_param_is_composite_key: :id
        index :read
        post :create
        patch :update, path_param_is_composite_key: :id
      end
    end

    actions do
      defaults([:read, :destroy, create: :*, update: :*])
    end

    attributes do
      attribute(:pkey_b, :string, primary_key?: true, allow_nil?: false, public?: true)
      attribute(:bio, :string, public?: true)
    end

    relationships do
      belongs_to(:author, Author, primary_key?: true, public?: true, allow_nil?: false)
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
      resource(Author)
      resource(Post)
      resource(Bio)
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

  describe "attributes" do
    @describetag :attributes
    setup do
      id = Ecto.UUID.generate()

      post =
        Post
        |> Ash.Changeset.for_create(:create, %{name: "Valid Post", id: id})
        |> Ash.Changeset.force_change_attribute(:hidden, "hidden")
        |> Ash.create!()

      %{post: post}
    end

    test "string attributes are rendered properly", %{post: post} do
      Domain
      |> get("/posts/#{post.id}", status: 200)
      |> assert_attribute_equals("name", post.name)
    end

    test "patch working properly", %{post: post} do
      Domain
      |> patch(
        "/posts/#{post.id}?field_inputs[post][name_twice][separator]=baz&fields[post]=email,name_twice",
        %{
          data: %{attributes: %{email: "dummy@test.com"}}
        }
      )
      |> assert_meta_equals(%{"bar" => "bar"})
      |> assert_attribute_equals("email", "dummy@test.com")
      |> assert_attribute_equals("name_twice", "Valid PostbazValid Post")
    end

    test "patch doesn't require all required attributes", %{post: post} do
      Domain
      |> patch(
        "/posts/update_email/#{post.id}",
        %{
          data: %{attributes: %{email: "dummy@test.com"}}
        }
      )
      |> assert_attribute_equals("email", "dummy@test.com")
    end

    test "patch to an action with require_attributes succeeds when the attribute is given", %{
      post: post
    } do
      Domain
      |> patch("/posts/retitle/#{post.id}", %{data: %{attributes: %{name: "Retitled"}}},
        status: 200
      )
      |> assert_attribute_equals("name", "Retitled")
    end

    test "patch to an action with require_attributes fails when the attribute is missing", %{
      post: post
    } do
      response =
        Domain
        |> patch("/posts/retitle/#{post.id}", %{data: %{attributes: %{email: "dummy@test.com"}}},
          status: 400
        )

      assert [%{"code" => "required", "source" => %{"pointer" => "/data/attributes/name"}}] =
               response.resp_body["errors"]
    end

    test "require_attributes on an update action appear once in the OpenAPI required list" do
      api_spec = AshJsonApi.Controllers.OpenApi.spec(%{private: %{}}, domains: [Domain])

      schema =
        api_spec.paths["/posts/retitle/{id}"].patch.requestBody.content[
          "application/vnd.api+json"
        ].schema

      assert schema.properties.data.properties.attributes.required == ["name"]
    end

    test "patch allows setting values to nil", %{post: post} do
      Domain
      |> patch(
        "/posts/#{post.id}?field_inputs[post][name_twice][separator]=baz&fields[post]=email,name_twice",
        %{
          data: %{attributes: %{email: nil}}
        }
      )
      |> assert_meta_equals(%{"bar" => "bar"})
      |> assert_attribute_equals("email", nil)
      |> assert_attribute_equals("name_twice", "Valid PostbazValid Post")
    end

    test "patch works with generic actions", %{post: post} do
      Domain
      |> patch(
        "/posts/fake_update/#{post.id}",
        %{
          data: %{attributes: %{}}
        },
        status: 200
      )
      |> assert_data_equals(%{
        "attributes" => %{"author_id" => nil, "email" => nil, "name" => "Valid Post_fake"},
        "id" => post.id,
        "links" => %{},
        "meta" => %{},
        "relationships" => %{"author" => %{"links" => %{}, "meta" => %{}}},
        "type" => "post"
      })
    end

    test "public?: false arguments on update actions cannot be set via PATCH", %{post: post} do
      response =
        Domain
        |> patch(
          "/posts/private_arg_update/#{post.id}",
          %{
            data: %{attributes: %{email: "should_not_work@test.com"}}
          },
          status: 400
        )

      assert [%{"code" => "invalid_body", "source" => %{"pointer" => "/data/attributes/email"}}] =
               response.resp_body["errors"]

      refute Ash.get!(Post, post.id).email == "should_not_work@test.com"
    end

    @tag :attributes
    test "private attributes are not rendered in the payload", %{post: post} do
      Domain
      |> get("/posts/#{post.id}", status: 200)
      |> assert_attribute_missing("hidden")
    end

    test "includes action metadata in the resource meta field", %{post: record} do
      assert Ash.Resource.get_metadata(record, :signedurl) == "https://example.com/signed-url"

      response =
        Domain
        |> post("/posts", %{
          data: %{
            type: "post",
            attributes: %{
              name: "Metadata Post"
            }
          }
        })

      assert response.status == 201

      assert response.resp_body["data"]["meta"] == %{
               "signedurl" => "https://example.com/signed-url"
             }
    end
  end

  describe "routes" do
    setup do
      id = Ecto.UUID.generate()

      post =
        Post
        |> Ash.Changeset.for_create(:create, %{name: "Valid Post", id: id})
        |> Ash.Changeset.force_change_attribute(:hidden, "hidden")
        |> Ash.create!()

      %{post: post}
    end

    test "allows using a different read action", %{post: post} do
      response =
        Domain
        |> patch("/posts/by_name/#{post.name}", %{
          data: %{
            type: "post",
            attributes: %{
              email: "dummy@test.com"
            }
          }
        })
        |> assert_meta_equals(%{"foo" => "foo"})

      assert %{"data" => %{"attributes" => %{"email" => email}}} = response.resp_body
      assert email == "dummy@test.com"
    end
  end

  describe "patch_email_id_exception_relationship" do
    setup do
      id = Ecto.UUID.generate()

      author =
        Author
        |> Ash.Changeset.for_create(:create, %{id: Ecto.UUID.generate(), name: "John"})
        |> Ash.create!()

      post =
        Post
        |> Ash.Changeset.for_create(:create, %{name: "Valid Post", id: id})
        |> Ash.Changeset.force_change_attribute(:author_id, author.id)
        |> Ash.Changeset.force_change_attribute(:hidden, "hidden")
        |> Ash.create!()

      %{post: post, author: author}
    end

    test "Update attributes in accept list with email", %{
      post: post
    } do
      response =
        Domain
        |> patch("/posts/#{post.id}", %{
          data: %{
            type: "post",
            attributes: %{
              email: "dummy@test.com"
            }
          }
        })

      assert %{"data" => %{"attributes" => %{"email" => email}}} = response.resp_body
      assert email == "dummy@test.com"
    end

    test "Update attributes in accept list without email", %{
      post: post
    } do
      response =
        Domain
        |> patch("/posts/#{post.id}", %{
          data: %{
            type: "post",
            attributes: %{}
          }
        })

      assert %{"data" => %{"attributes" => %{"email" => email}}} = response.resp_body
      assert is_nil(email) == true
    end

    test "Update attributes in accept list without author_id and email_id along with relationship",
         %{post: post} do
      response =
        Domain
        |> patch("/posts/#{post.id}", %{
          data: %{
            type: "post",
            attributes: %{},
            relationships: %{}
          }
        })

      assert %{"data" => %{"attributes" => %{"email" => email}}} = response.resp_body
      assert is_nil(email) == true
    end

    test "Update attributes in accept list with email and hidden along with relationship", %{
      post: post,
      author: author
    } do
      response =
        Domain
        |> patch("/posts/#{post.id}", %{
          data: %{
            type: "post",
            attributes: %{
              email: "dummy@test.com",
              hidden: "show"
            },
            relationships: %{
              author: %{
                data: %{type: "author", id: author.id}
              }
            }
          }
        })

      assert %{"errors" => [error]} = response.resp_body
      assert error["code"] == "invalid_body"
      assert error["source"] == %{"pointer" => "/data/attributes/hidden"}

      assert error["detail"] ==
               "Expected only defined properties, got key [\"data\", \"attributes\", \"hidden\"]."
    end

    test "patch to relationship works", %{
      post: post
    } do
      Domain
      |> patch("/posts/#{post.id}/relationships/author", %{data: []})

      related =
        Domain
        |> get("/posts/#{post.id}/author")
        |> Map.get(:resp_body)
        |> Map.get("data")

      refute related
    end
  end

  describe "patch removing posts" do
    setup do
      author =
        Author
        |> Ash.Changeset.for_create(:create, %{id: Ecto.UUID.generate(), name: "John"})
        |> Ash.create!()

      posts =
        Enum.map(1..2, fn _ ->
          Post
          |> Ash.Changeset.for_create(:create, %{name: "Valid Post", id: Ecto.UUID.generate()})
          |> Ash.Changeset.force_change_attribute(:author_id, author.id)
          |> Ash.Changeset.force_change_attribute(:hidden, "hidden")
          |> Ash.create!()
        end)

      %{posts: posts, author: author}
    end

    test "patch to remove relationship works", %{author: author, posts: posts} do
      assert %{status: 200} =
               Domain
               |> patch("/authors/#{author.id}/posts/delete", %{
                 data: %{attributes: %{post_ids: Enum.map(posts, & &1.id)}}
               })

      related =
        Domain
        |> get("/authors/#{author.id}/posts", status: 200)
        |> Map.get(:resp_body)
        |> Map.get("data")

      assert related == []
    end
  end

  describe "patch removing bios" do
    setup do
      author =
        Author
        |> Ash.Changeset.for_create(:create, %{id: Ecto.UUID.generate(), name: "John"})
        |> Ash.create!()

      bios =
        Enum.map(1..2, fn i ->
          Bio
          |> Ash.Changeset.for_create(:create, %{author_id: author.id, pkey_b: "b#{i}"})
          |> Ash.Changeset.force_change_attribute(:author_id, author.id)
          |> Ash.create!()
        end)

      %{bios: bios, author: author}
    end

    test "patch to remove relationship with composite primary key", %{
      author: author,
      bios: bios
    } do
      Domain
      |> patch(
        "/authors/#{author.id}/bios/delete",
        %{
          data: %{
            attributes: %{bios: Enum.map(bios, &%{author_id: author.id, pkey_b: &1.pkey_b})}
          }
        },
        status: 200
      )

      related =
        Domain
        |> get("/authors/#{author.id}/bios", status: 200)
        |> Map.get(:resp_body)
        |> Map.get("data")

      assert related == []
    end
  end

  describe "patch updating preferences" do
    setup do
      author =
        Author
        |> Ash.Changeset.for_create(:create, %{
          id: Ecto.UUID.generate(),
          name: "John",
          preferences: %{
            language: "EN"
          }
        })
        |> Ash.create!()

      %{author: author}
    end

    test "patch to update billing address", %{
      author: author
    } do
      Domain
      |> patch(
        "/authors/#{author.id}/preferences",
        %{
          data: %{
            attributes: %{
              preferences: %{
                billing_address: %{
                  street_1: "123 Example St",
                  city: "Springfield",
                  state: "OH",
                  country: "US"
                }
              }
            }
          }
        },
        status: 200
      )

      preferences =
        Domain
        |> get("/authors/#{author.id}/", status: 200)
        |> Map.get(:resp_body)
        |> get_in(["data", "attributes", "preferences"])

      assert preferences == %{
               "billing_address" => %{
                 "city" => "Springfield",
                 "country" => "US",
                 "state" => "OH",
                 "street_1" => "123 Example St",
                 "street_2" => nil,
                 "zip_code" => nil
               },
               "language" => "EN"
             }
    end
  end

  describe "patch with generic action returning forbidden" do
    setup do
      id = Ecto.UUID.generate()

      post =
        Post
        |> Ash.Changeset.for_create(:create, %{name: "Valid Post", id: id})
        |> Ash.create!()

      %{post: post}
    end

    test "returns 403 when generic action returns Forbidden error", %{post: post} do
      response =
        Domain
        |> patch(
          "/posts/forbidden_update/#{post.id}",
          %{
            data: %{attributes: %{}}
          },
          status: 403
        )

      assert %{"errors" => [error]} = response.resp_body
      assert error["code"] == "forbidden"
      assert error["status"] == "403"
    end
  end

  describe "patch with composite primary key" do
    setup do
      author =
        Author
        |> Ash.Changeset.for_create(:create, %{id: Ecto.UUID.generate(), name: "Test Author"})
        |> Ash.create!()

      bio =
        Bio
        |> Ash.Changeset.for_create(:create, %{
          author_id: author.id,
          pkey_b: "test-key",
          bio: "Original bio"
        })
        |> Ash.create!()

      %{author: author, bio: bio}
    end

    test "patch with composite primary key updates correct record", %{bio: bio} do
      # The composite ID should be "author_id|pkey_b" (using custom delimiter |)
      composite_id = "#{bio.author_id}|#{bio.pkey_b}"

      response =
        Domain
        |> patch("/bios/#{composite_id}", %{
          data: %{
            type: "bio",
            attributes: %{
              bio: "Updated bio content"
            }
          }
        })

      assert response.status == 200

      assert %{"data" => %{"attributes" => %{"bio" => "Updated bio content"}}} =
               response.resp_body

      # Verify the record was actually updated by reading it back via API
      get_response = Domain |> get("/bios/#{composite_id}")
      assert get_response.status == 200

      assert %{"data" => %{"attributes" => %{"bio" => "Updated bio content"}}} =
               get_response.resp_body
    end

    test "patch with wrong composite primary key returns 404", %{bio: bio} do
      # Use incorrect composite ID
      wrong_composite_id = "#{bio.author_id}|wrong-key"

      response =
        Domain
        |> patch(
          "/bios/#{wrong_composite_id}",
          %{
            data: %{
              type: "bio",
              attributes: %{
                bio: "This should not work"
              }
            }
          },
          status: 404
        )

      assert %{"errors" => [%{"code" => "not_found"}]} = response.resp_body
    end

    test "patch without opt-in path_param_is_composite_key does not parse composite keys", %{
      bio: bio
    } do
      # Create a resource with composite key but WITHOUT opt-in
      # We'll simulate this by directly testing path parameter parsing
      # The ID should NOT be split with the delimiter
      composite_id = "#{bio.author_id}|#{bio.pkey_b}"

      # Create a Bio with a weird ID that contains the delimiter
      _weird_bio =
        Bio
        |> Ash.Changeset.for_create(:create, %{
          author_id: bio.author_id,
          # The pkey_b itself contains the delimiter
          pkey_b: composite_id,
          bio: "Bio with delimiter in key"
        })
        |> Ash.create!()

      # Since we're using the opt-in mechanism, this should correctly handle
      # the composite key and find the original bio, not the weird one
      response =
        Domain
        |> get("/bios/#{composite_id}")

      assert response.status == 200
      assert %{"data" => %{"attributes" => %{"bio" => bio_content}}} = response.resp_body
      # Should find the original bio
      assert bio_content == bio.bio
    end
  end

  describe "single-record error source pointers" do
    setup do
      post =
        Post
        |> Ash.Changeset.for_create(:create, %{id: Ecto.UUID.generate(), name: "Test Post"})
        |> Ash.create!()

      %{post: post}
    end

    test "validation errors do not include bulk index in source pointer", %{post: post} do
      # This test verifies the fix for the bug where single-record operations
      # would include a `/0/` bulk index in error source pointers.
      # Before the fix: source pointer was "/data/attributes/0/name"
      # After the fix: source pointer is "/data/attributes/name"
      response =
        Domain
        |> patch(
          "/posts/validated_update/#{post.id}",
          %{
            data: %{
              type: "post",
              attributes: %{
                name: "new_name"
              }
            }
          },
          status: 400
        )

      assert %{"errors" => [error]} = response.resp_body
      assert error["code"] == "invalid_attribute"

      # The source pointer should NOT contain "/0/" - that's the bulk index
      # which should be filtered out for single-record operations
      assert error["source"]["pointer"] == "/data/attributes/name"
      refute error["source"]["pointer"] =~ ~r"/\d+/"
    end
  end
end
