# SPDX-FileCopyrightText: 2019 ash_json_api contributors <https://github.com/ash-project/ash_json_api/graphs/contributors>
#
# SPDX-License-Identifier: MIT

defmodule Test.Acceptance.RelatedFilterInputTest do
  use ExUnit.Case, async: true

  defmodule Team do
    use Ash.Resource,
      domain: Test.Acceptance.RelatedFilterInputTest.Domain,
      data_layer: Ash.DataLayer.Ets,
      extensions: [AshJsonApi.Resource]

    ets do
      private?(true)
    end

    json_api do
      type("team")

      routes do
        base("/teams")
        related(:members, :read)
        relationship(:members, :read)
        related(:lead, :read)
      end
    end

    actions do
      defaults([:read, create: :*, update: :*])
    end

    attributes do
      uuid_primary_key(:id)
      attribute(:name, :string, public?: true)
    end

    relationships do
      has_many(:members, Test.Acceptance.RelatedFilterInputTest.User, public?: true)

      belongs_to(:lead, Test.Acceptance.RelatedFilterInputTest.User,
        public?: true,
        attribute_writable?: true
      )
    end
  end

  defmodule User do
    use Ash.Resource,
      domain: Test.Acceptance.RelatedFilterInputTest.Domain,
      data_layer: Ash.DataLayer.Ets,
      extensions: [AshJsonApi.Resource],
      authorizers: [Ash.Policy.Authorizer]

    ets do
      private?(true)
    end

    json_api do
      type("user")

      routes do
        base("/users")
        index(:read)
      end
    end

    actions do
      defaults([:read])

      create :create do
        primary?(true)
        accept([:name, :email, :api_token, :team_id])
      end
    end

    policies do
      policy action_type(:read) do
        authorize_if(always())
      end
    end

    field_policies do
      field_policy :email do
        authorize_if(actor_attribute_equals(:admin, true))
      end

      field_policy :* do
        authorize_if(always())
      end
    end

    attributes do
      uuid_primary_key(:id)
      attribute(:name, :string, public?: true)
      attribute(:email, :string, public?: true)
      attribute(:api_token, :string, public?: false, sensitive?: true)
    end

    relationships do
      belongs_to(:team, Test.Acceptance.RelatedFilterInputTest.Team,
        public?: true,
        attribute_writable?: true
      )

      has_many(:notes, Test.Acceptance.RelatedFilterInputTest.Note, public?: true)
    end
  end

  defmodule Note do
    use Ash.Resource,
      domain: Test.Acceptance.RelatedFilterInputTest.Domain,
      data_layer: Ash.DataLayer.Ets,
      extensions: [AshJsonApi.Resource],
      authorizers: [Ash.Policy.Authorizer]

    ets do
      private?(true)
    end

    json_api do
      type("note")
    end

    actions do
      defaults([:read, create: :*])
    end

    policies do
      policy action_type(:read) do
        authorize_if(actor_attribute_equals(:admin, true))
      end
    end

    attributes do
      uuid_primary_key(:id)
      attribute(:body, :string, public?: true)
    end

    relationships do
      belongs_to(:user, Test.Acceptance.RelatedFilterInputTest.User,
        public?: true,
        attribute_writable?: true
      )
    end
  end

  defmodule Domain do
    use Ash.Domain,
      otp_app: :ash_json_api,
      extensions: [AshJsonApi.Domain],
      validate_config_inclusion?: false

    json_api do
      log_errors?(false)
    end

    resources do
      resource(Team)
      resource(User)
      resource(Note)
    end
  end

  defmodule Router do
    use AshJsonApi.Router, domain: Domain
  end

  import AshJsonApi.Test

  setup do
    Application.put_env(:ash_json_api, Domain, json_api: [test_router: Router])

    create = fn resource, attrs -> Ash.create!(resource, attrs, authorize?: false) end

    team = create.(Team, %{name: "blue"})

    alice =
      create.(User, %{
        name: "alice",
        email: "alice@corp.example",
        api_token: "tok_alice",
        team_id: team.id
      })

    bob =
      create.(User, %{
        name: "bob",
        email: "bob@corp.example",
        api_token: "tok_bob",
        team_id: team.id
      })

    create.(Note, %{body: "merger on friday", user_id: alice.id})
    Ash.update!(team, %{lead_id: alice.id}, authorize?: false)

    %{team: team, alice: alice, bob: bob}
  end

  defp ids(conn), do: conn.resp_body["data"] |> List.wrap() |> Enum.map(& &1["id"]) |> Enum.sort()

  defp filtered(path, filter, actor) do
    query = Plug.Conn.Query.encode(%{filter: filter})
    get(Domain, "#{path}?#{query}", actor: actor)
  end

  test "filtering a related route by a public field still works", %{
    team: team,
    alice: alice,
    bob: bob
  } do
    conn = filtered("/teams/#{team.id}/members", %{name: "alice"}, bob)
    assert conn.status == 200
    assert ids(conn) == [alice.id]
  end

  for {label, path} <- [
        {"related", "/teams/:team/members"},
        {"relationship", "/teams/:team/relationships/members"},
        {"to-one related", "/teams/:team/lead"}
      ] do
    test "a #{label} route refuses a filter on a private attribute", %{team: team, bob: bob} do
      path = String.replace(unquote(path), ":team", team.id)
      conn = filtered(path, %{api_token: %{contains: "tok_alice"}}, bob)
      assert conn.status == 400
    end
  end

  test "a related route does not match on a field hidden by a field policy", %{
    team: team,
    bob: bob
  } do
    conn = filtered("/teams/#{team.id}/members", %{email: "alice@corp.example"}, bob)
    assert conn.status == 200
    assert ids(conn) == []
  end

  test "a related route does not match on related records hidden by a read policy", %{
    team: team,
    bob: bob
  } do
    conn = filtered("/teams/#{team.id}/members", %{notes: %{body: %{contains: "merger"}}}, bob)
    assert conn.status == 200
    assert ids(conn) == []
  end
end
