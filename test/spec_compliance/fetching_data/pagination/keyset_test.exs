# SPDX-FileCopyrightText: 2019 ash_json_api contributors <https://github.com/ash-project/ash_json_api/graphs/contributors>
#
# SPDX-License-Identifier: MIT

defmodule AshJsonApiTest.FetchingData.Pagination.Keyset do
  use ExUnit.Case

  @moduletag :json_api_spec_1_0

  # credo:disable-for-this-file Credo.Check.Readability.MaxLineLength
  defmodule Post do
    use Ash.Resource,
      domain: AshJsonApiTest.FetchingData.Pagination.Keyset.Domain,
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
        get(:read)
        index(:read)
      end
    end

    actions do
      default_accept(:*)
      defaults([:create, :update, :destroy])

      read :read do
        primary? true

        pagination(
          keyset?: true,
          default_limit: 5
        )
      end
    end

    attributes do
      uuid_primary_key(:id)
      attribute(:name, :string, public?: true)

      timestamps(public?: true)
    end
  end

  defmodule Domain do
    use Ash.Domain,
      otp_app: :ash_json_api,
      extensions: [
        AshJsonApi.Domain
      ]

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

  # JSON:API 1.0 Specification
  # --------------------------
  # A server MAY choose to limit the number of resources returned in a response to a subset (“page”) of the whole set available.
  # --------------------------
  describe "[Keyset] limit" do
    @describetag :spec_may
    setup do
      # Create 10 posts

      posts =
        for index <- 1..15 do
          Post
          |> Ash.Changeset.for_create(:create, %{name: "foo-#{index}"})
          |> Ash.create!()
        end

      [posts: posts]
    end

    test "uses default limit for action" do
      # Read first 5 posts
      # Prev: 1, Next: 5
      # 1,2,3,4,5,6,7,8,9,10,11,12,13,14,15
      # |-------|--------------------------

      conn = get(Domain, "/posts", status: 200)

      assert %{"data" => data} = conn.resp_body

      assert Enum.count(data) == 5
    end

    test "respects limit when set in the query" do
      # Read first 8 posts
      # Prev: 1, Next: 8
      # 1,2,3,4,5,6,7,8,9,10,11,12,13,14,15
      # |-------------|--------------------

      page_size = 8

      conn = get(Domain, "/posts?page[limit]=#{page_size}", status: 200)

      assert %{"data" => data} = conn.resp_body

      assert Enum.count(data) == page_size
    end
  end

  # JSON:API 1.0 Specification
  # --------------------------
  # A server MAY provide links to traverse a paginated data set (“pagination links”).
  # --------------------------
  # Pagination links MUST appear in the links object that corresponds to a collection.
  # --------------------------
  #
  # To paginate the primary data, supply pagination links in the top-level links object.
  # To paginate an included collection returned in a compound document, supply pagination links in the corresponding links object.

  describe "[Keyset] pagination links location" do
    @describetag :spec_may
    setup do
      posts =
        for index <- 1..15 do
          Post
          |> Ash.Changeset.for_create(:create, %{name: "foo-#{index}"})
          |> Ash.create!()
        end

      [posts: posts]
    end

    test "next, prev, first & self links are present" do
      # Read first 10 posts
      # Prev: 1, Next: 10
      # 1,2,3,4,5,6,7,8,9,10,11,12,13,14,15
      # |------------------|---------------

      initial_page_size = 10
      page_size = 5

      {:ok, %Ash.Page.Keyset{} = keyset} =
        Ash.read(Ash.Query.sort(Post, inserted_at: :desc), page: [limit: initial_page_size])

      cursor_at_post_10 = List.last(keyset.results).__metadata__.keyset

      # Paginate backwards 5 posts
      # Next & Prev cursors
      # Prev: 5, Next: 9
      # 1,2,3,4,5,6,7,8,9,10,11,12,13,14,15
      # --------|-------|------------------

      {:ok, %Ash.Page.Keyset{} = keyset} =
        Ash.read(Ash.Query.sort(Post, inserted_at: :desc),
          page: [before: cursor_at_post_10, limit: page_size]
        )

      encoded_query_params =
        URI.encode_query(%{
          "sort" => "-inserted_at",
          "page[before]" => cursor_at_post_10
        })

      conn = get(Domain, "/posts?#{encoded_query_params}", status: 200)

      after_cursor = List.last(keyset.results).__metadata__.keyset
      before_cursor = List.first(keyset.results).__metadata__.keyset

      assert_equal_links(conn, %{
        "first" => "http://www.example.com/posts?page[limit]=#{page_size}&sort=-inserted_at",
        "self" =>
          "http://www.example.com/posts?page[limit]=#{page_size}&#{encode_page_query(%{before: cursor_at_post_10})}&sort=-inserted_at",
        "next" =>
          "http://www.example.com/posts?#{encode_page_query(%{after: after_cursor})}&page[limit]=#{page_size}&sort=-inserted_at",
        "prev" =>
          "http://www.example.com/posts?page[limit]=#{page_size}&#{encode_page_query(%{before: before_cursor})}&sort=-inserted_at"
      })
    end
  end

  # JSON:API 1.0 Specification
  # --------------------------
  # The following keys MUST be used for pagination links:
  # first: the first page of data
  # last: the last page of data
  # prev: the previous page of data
  # next: the next page of data
  #
  # Following examples from https://jsonapi.org/profiles/ethanresnick/cursor-pagination/#auto-id-links
  # Keys MUST either be omitted or have a null value to indicate that a particular link is unavailable.
  # --------------------------
  describe "[Keyset] pagination keys" do
    @describetag :spec_may
    setup do
      posts =
        for index <- 1..15 do
          Post
          |> Ash.Changeset.for_create(:create, %{name: "foo-#{index}"})
          |> Ash.create!()
        end

      [posts: posts, page_size: 5]
    end

    test "[Initial] when paginating with no cursors set and there are results, next is set, prev is nil" do
      # Read first 5 posts
      # Prev: 1, Next: 5
      # 1,2,3,4,5,6,7,8,9,10,11,12,13,14,15
      # |-------|--------------------------

      page_size = 5

      {:ok, %Ash.Page.Keyset{} = keyset} =
        Ash.read(Ash.Query.sort(Post, inserted_at: :desc), page: [limit: page_size])

      encoded_query_params =
        URI.encode_query(%{
          "sort" => "-inserted_at",
          "page[size]" => page_size
        })

      conn = get(Domain, "/posts?#{encoded_query_params}", status: 200)

      after_cursor = List.last(keyset.results).__metadata__.keyset

      assert_equal_links(conn, %{
        "first" => "http://www.example.com/posts?page[limit]=#{page_size}&sort=-inserted_at",
        "self" => "http://www.example.com/posts?page[limit]=#{page_size}&sort=-inserted_at",
        "next" =>
          "http://www.example.com/posts?#{encode_page_query(%{after: after_cursor})}&page[limit]=#{page_size}&sort=-inserted_at",
        "prev" => nil
      })
    end

    test "[Before] when there are no more results, prev is nil" do
      # Read first 5 posts
      # 1,2,3,4,5,6,7,8,9,10,11,12,13,14,15
      # |-------|--------------------------

      page_size = 5

      {:ok, %Ash.Page.Keyset{} = keyset} =
        Ash.read(Ash.Query.sort(Post, inserted_at: :desc), page: [limit: page_size])

      cursor_at_post_5 = List.last(keyset.results).__metadata__.keyset

      # Paginate backwards 5 posts
      # Next & Prev cursors
      # Prev: nil, Next: 4
      # 1,2,3,4,5,6,7,8,9,10,11,12,13,14,15
      # |-----|----------------------------

      {:ok, %Ash.Page.Keyset{} = keyset} =
        Ash.read(Ash.Query.sort(Post, inserted_at: :desc),
          page: [before: cursor_at_post_5, limit: page_size]
        )

      encoded_query_params =
        URI.encode_query(%{
          "sort" => "-inserted_at",
          "page[before]" => cursor_at_post_5
        })

      conn = get(Domain, "/posts?#{encoded_query_params}", status: 200)

      after_cursor = List.last(keyset.results).__metadata__.keyset

      assert_equal_links(conn, %{
        "first" => "http://www.example.com/posts?page[limit]=#{page_size}&sort=-inserted_at",
        "self" =>
          "http://www.example.com/posts?page[limit]=#{page_size}&#{encode_page_query(%{before: cursor_at_post_5})}&sort=-inserted_at",
        "next" =>
          "http://www.example.com/posts?#{encode_page_query(%{after: after_cursor})}&page[limit]=#{page_size}&sort=-inserted_at",
        "prev" => nil
      })
    end

    test "[Before] when there are results, prev and next are set" do
      # Read first 10 posts
      # Prev: 1, Next: 10
      # 1,2,3,4,5,6,7,8,9,10,11,12,13,14,15
      # |------------------|---------------

      initial_page_size = 10
      page_size = 5

      {:ok, %Ash.Page.Keyset{} = keyset} =
        Ash.read(Ash.Query.sort(Post, inserted_at: :desc), page: [limit: initial_page_size])

      cursor_at_post_10 = List.last(keyset.results).__metadata__.keyset

      # Paginate backwards 5 posts
      # Next & Prev cursors
      # Prev: 5, Next: 9
      # 1,2,3,4,5,6,7,8,9,10,11,12,13,14,15
      # --------|-------|------------------

      {:ok, %Ash.Page.Keyset{} = keyset} =
        Ash.read(Ash.Query.sort(Post, inserted_at: :desc),
          page: [before: cursor_at_post_10, limit: page_size]
        )

      encoded_query_params =
        URI.encode_query(%{
          "sort" => "-inserted_at",
          "page[before]" => cursor_at_post_10
        })

      conn =
        get(
          Domain,
          "/posts?#{encoded_query_params}",
          status: 200
        )

      after_cursor = List.last(keyset.results).__metadata__.keyset
      before_cursor = List.first(keyset.results).__metadata__.keyset

      assert_equal_links(conn, %{
        "first" => "http://www.example.com/posts?page[limit]=#{page_size}&sort=-inserted_at",
        "self" =>
          "http://www.example.com/posts?page[limit]=#{page_size}&#{encode_page_query(%{before: cursor_at_post_10})}&sort=-inserted_at",
        "next" =>
          "http://www.example.com/posts?#{encode_page_query(%{after: after_cursor})}&page[limit]=#{page_size}&sort=-inserted_at",
        "prev" =>
          "http://www.example.com/posts?page[limit]=#{page_size}&#{encode_page_query(%{before: before_cursor})}&sort=-inserted_at"
      })
    end

    # FIX: Not sure why, but getting invalid keyset here sometimes...
    test "[After] when there are results, prev & next are set" do
      # Read first 5 posts
      # Prev: 1, Next: 5
      # 1,2,3,4,5,6,7,8,9,10,11,12,13,14,15
      # |-------|--------------------------

      page_size = 5

      {:ok, %Ash.Page.Keyset{} = keyset_at_5} =
        Ash.read(Ash.Query.sort(Post, inserted_at: :desc), page: [limit: page_size])

      after_cursor_at_5 = List.last(keyset_at_5.results).__metadata__.keyset

      # Read next 5 posts
      # Prev: 6, Next: 10
      # 1,2,3,4,5,6,7,8,9,10,11,12,13,14,15
      # ----------|--------|---------------
      encoded_query_params =
        URI.encode_query(%{
          "sort" => "-inserted_at",
          "page[size]" => page_size,
          "page[after]" => after_cursor_at_5
        })

      conn =
        get(
          Domain,
          "/posts?#{encoded_query_params}",
          status: 200
        )

      {:ok, %Ash.Page.Keyset{} = keyset_at_10} =
        Ash.read(Ash.Query.sort(Post, inserted_at: :desc),
          page: [after: after_cursor_at_5, limit: page_size]
        )

      after_cursor = List.last(keyset_at_10.results).__metadata__.keyset
      before_cursor = List.first(keyset_at_10.results).__metadata__.keyset

      assert_equal_links(conn, %{
        "first" => "http://www.example.com/posts?page[limit]=#{page_size}&sort=-inserted_at",
        "self" =>
          "http://www.example.com/posts?#{encode_page_query(%{after: after_cursor_at_5})}&page[limit]=#{page_size}&sort=-inserted_at",
        "next" =>
          "http://www.example.com/posts?#{encode_page_query(%{after: after_cursor})}&page[limit]=#{page_size}&sort=-inserted_at",
        "prev" =>
          "http://www.example.com/posts?page[limit]=#{page_size}&#{encode_page_query(%{before: before_cursor})}&sort=-inserted_at"
      })
    end

    test "[After] when there are no more results, next is nil" do
      # Read all 10 posts
      # Prev: 1, Next: 10
      # 1,2,3,4,5,6,7,8,9,10,11,12,13,14,15
      # |------------------|---------------

      initial_page_size = 10
      page_size = 5

      {:ok, %Ash.Page.Keyset{} = keyset_at_10} =
        Ash.read(Ash.Query.sort(Post, inserted_at: :desc), page: [limit: initial_page_size])

      after_cursor_at_10 = List.last(keyset_at_10.results).__metadata__.keyset

      # Read next 5 posts
      # Prev: 6, Next: 10
      # 1,2,3,4,5,6,7,8,9,10,11,12,13,14,15
      # -------------------|--------------|
      encoded_query_params =
        URI.encode_query(%{
          "sort" => "-inserted_at",
          "page[size]" => page_size,
          "page[after]" => after_cursor_at_10
        })

      conn =
        get(
          Domain,
          "/posts?#{encoded_query_params}",
          status: 200
        )

      {:ok, %Ash.Page.Keyset{} = keyset_at_15} =
        Ash.read(Ash.Query.sort(Post, inserted_at: :desc),
          page: [after: after_cursor_at_10, limit: page_size]
        )

      before_cursor = List.first(keyset_at_15.results).__metadata__.keyset

      assert_equal_links(conn, %{
        "first" => "http://www.example.com/posts?page[limit]=#{page_size}&sort=-inserted_at",
        "self" =>
          "http://www.example.com/posts?#{encode_page_query(%{after: after_cursor_at_10})}&page[limit]=#{page_size}&sort=-inserted_at",
        "next" => nil,
        "prev" =>
          "http://www.example.com/posts?page[limit]=#{page_size}&#{encode_page_query(%{before: before_cursor})}&sort=-inserted_at"
      })
    end

    test "[After] when there are no results after the cursor, next is nil and prev goes back before the cursor" do
      # Read all 15 posts, then page after the last one
      # 1,2,3,4,5,6,7,8,9,10,11,12,13,14,15
      # ----------------------------------|

      page_size = 5

      {:ok, %Ash.Page.Keyset{} = keyset} =
        Ash.read(Ash.Query.sort(Post, inserted_at: :desc), page: [limit: 15])

      cursor_at_post_15 = List.last(keyset.results).__metadata__.keyset

      encoded_query_params =
        URI.encode_query(%{
          "sort" => "-inserted_at",
          "page[after]" => cursor_at_post_15
        })

      conn = get(Domain, "/posts?#{encoded_query_params}", status: 200)

      assert %{"data" => []} = conn.resp_body

      assert_equal_links(conn, %{
        "first" => "http://www.example.com/posts?page[limit]=#{page_size}&sort=-inserted_at",
        "self" =>
          "http://www.example.com/posts?#{encode_page_query(%{after: cursor_at_post_15})}&page[limit]=#{page_size}&sort=-inserted_at",
        "next" => nil,
        "prev" =>
          "http://www.example.com/posts?page[limit]=#{page_size}&#{encode_page_query(%{before: cursor_at_post_15})}&sort=-inserted_at"
      })

      # The prev link is a page a client can read: the five posts before post 15
      "http://www.example.com" <> prev = conn.resp_body["links"]["prev"]
      assert %{"data" => posts} = get(Domain, prev, status: 200).resp_body
      assert length(posts) == page_size
    end

    test "[Before] when there are no results before the cursor, prev is nil and next goes back after the cursor" do
      # Read the first post, then page before it
      # 1,2,3,4,5,6,7,8,9,10,11,12,13,14,15
      # |----------------------------------

      page_size = 5

      {:ok, %Ash.Page.Keyset{} = keyset} =
        Ash.read(Ash.Query.sort(Post, inserted_at: :desc), page: [limit: page_size])

      cursor_at_post_1 = List.first(keyset.results).__metadata__.keyset

      encoded_query_params =
        URI.encode_query(%{
          "sort" => "-inserted_at",
          "page[before]" => cursor_at_post_1
        })

      conn = get(Domain, "/posts?#{encoded_query_params}", status: 200)

      assert %{"data" => []} = conn.resp_body

      assert_equal_links(conn, %{
        "first" => "http://www.example.com/posts?page[limit]=#{page_size}&sort=-inserted_at",
        "self" =>
          "http://www.example.com/posts?page[limit]=#{page_size}&#{encode_page_query(%{before: cursor_at_post_1})}&sort=-inserted_at",
        "next" =>
          "http://www.example.com/posts?#{encode_page_query(%{after: cursor_at_post_1})}&page[limit]=#{page_size}&sort=-inserted_at",
        "prev" => nil
      })

      # The next link is a page a client can read: the five posts after post 1
      "http://www.example.com" <> next = conn.resp_body["links"]["next"]
      assert %{"data" => posts} = get(Domain, next, status: 200).resp_body
      assert length(posts) == page_size
    end

    test "when count is true page[count] is present in links" do
      # Read first 5 posts
      # 1,2,3,4,5,6,7,8,9,10,11,12,13,14,15
      # ----------|--------|---------------

      page_size = 5

      {:ok, %Ash.Page.Keyset{} = keyset} =
        Ash.read(Ash.Query.sort(Post, inserted_at: :desc),
          page: [limit: page_size, count: true]
        )

      initial_after_cursor = List.last(keyset.results).__metadata__.keyset

      {:ok, %Ash.Page.Keyset{} = keyset_at_10} =
        Ash.read(Ash.Query.sort(Post, inserted_at: :desc),
          page: [after: initial_after_cursor, limit: page_size, count: true]
        )

      encoded_query_params =
        URI.encode_query(%{
          "sort" => "-inserted_at",
          "page[after]" => initial_after_cursor,
          "page[count]" => true
        })

      conn =
        get(
          Domain,
          "/posts?#{encoded_query_params}",
          status: 200
        )

      before_cursor = List.first(keyset_at_10.results).__metadata__.keyset
      after_cursor = List.last(keyset_at_10.results).__metadata__.keyset

      assert_equal_links(conn, %{
        "first" =>
          "http://www.example.com/posts?page[count]=true&page[limit]=#{page_size}&sort=-inserted_at",
        "self" =>
          "http://www.example.com/posts?page[count]=true&#{encode_page_query(%{after: initial_after_cursor})}&page[limit]=#{page_size}&sort=-inserted_at",
        "next" =>
          "http://www.example.com/posts?page[count]=true&#{encode_page_query(%{after: after_cursor})}&page[limit]=#{page_size}&sort=-inserted_at",
        "prev" =>
          "http://www.example.com/posts?page[count]=true&page[limit]=#{page_size}&#{encode_page_query(%{before: before_cursor})}&sort=-inserted_at"
      })
    end
  end

  # ** Not sure what this is supposed to do

  # @tag :spec_may
  # # JSON:API 1.0 Specification
  # # --------------------------
  # # Concepts of order, as expressed in the naming of pagination links, MUST remain consistent with JSON:API’s pagination rules.
  # # --------------------------
  # describe "[Keyset] pagination links order" do
  # end

  # Maybe duplicate work from [Keyset] pagination keys, not sure if we should seperate this test
  # @tag :spec_may
  # # JSON:API 1.0 Specification
  # # --------------------------
  # # The page query parameter is reserved for pagination. Servers and clients SHOULD use this key for pagination operations.
  # # Following examples from https://jsonapi.org/profiles/ethanresnick/cursor-pagination/#auto-id-query-parameters
  # # --------------------------
  # describe "[Keyset] page query param" do

  # end

  # JSON:API 1.0 Specification
  # --------------------------
  # The pagination metadata MAY contain a `total` member containing an integer indicating the total number of items
  # in the list of results that's being paginated
  # --------------------------
  # Using examples from https://jsonapi.org/profiles/ethanresnick/cursor-pagination/#auto-id-collection-sizes
  describe "[Keyset] Pagination meta" do
    @describetag :spec_may
    setup do
      posts =
        for index <- 1..15 do
          Post
          |> Ash.Changeset.for_create(:create, %{name: "foo-#{index}"})
          |> Ash.create!()
        end

      [posts: posts, page_size: 5]
    end

    test "collection total is included when specified" do
      page_size = 5

      encoded_query_params =
        URI.encode_query(%{
          "sort" => "-inserted_at",
          "page[size]" => page_size,
          "page[count]" => true
        })

      conn =
        get(
          Domain,
          "/posts?#{encoded_query_params}",
          status: 200
        )

      assert %{"meta" => meta} = conn.resp_body

      assert meta == %{"page" => %{"total" => 15, "limit" => 5}}
    end

    test "collection total is not present when count is false" do
      page_size = 5

      encoded_query_params =
        URI.encode_query(%{
          "sort" => "-inserted_at",
          "page[size]" => page_size,
          "page[count]" => false
        })

      conn =
        get(
          Domain,
          "/posts?#{encoded_query_params}",
          status: 200
        )

      assert %{"meta" => meta} = conn.resp_body

      refute Map.has_key?(meta["page"], "total")
    end
  end

  defp encode_page_query(page) do
    Plug.Conn.Query.encode(%{page: page})
  end

  # Figure out what our pagination strategy is from this note:
  # Note: JSON:API is agnostic about the pagination strategy used by a server.
  # Effective pagination strategies include (but are not limited to): page-based, offset-based, and cursor-based.
  # The page query parameter can be used as a basis for any of these strategies.
  # For example, a page-based strategy might use query parameters such as page[number] and page[size], an offset-based strategy might use page[offset] and page[limit], while a cursor-based strategy might use page[cursor].

  # Figure out what to do about this note about unencoded characters
  # Note: The example query parameters above use unencoded [ and ] characters simply for readability. In practice, these characters must be percent-encoded, per the requirements in RFC 3986.

  # Figure out what to do about this note about pagination with INDEX requests...
  # Note: This section applies to any endpoint that responds with a resource collection as primary data, regardless of the request type.
end
