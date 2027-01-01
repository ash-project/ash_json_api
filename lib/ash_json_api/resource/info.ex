# SPDX-FileCopyrightText: 2019 ash_json_api contributors <https://github.com/ash-project/ash_json_api/graphs/contributors>
#
# SPDX-License-Identifier: MIT

defmodule AshJsonApi.Resource.Info do
  @moduledoc "Introspection helpers for AshJsonApi.Resource"

  alias Spark.Dsl.Extension

  def type(resource) do
    Extension.get_opt(resource, [:json_api], :type, nil, false)
  end

  def derive_filter?(resource) do
    Extension.get_opt(resource, [:json_api], :derive_filter?, true, false)
  end

  def derive_sort?(resource) do
    Extension.get_opt(resource, [:json_api], :derive_sort?, true, false)
  end

  def always_include_linkage(resource) do
    Extension.get_opt(resource, [:json_api], :always_include_linkage, [], false)
  end

  def includes(resource) do
    Extension.get_opt(resource, [:json_api], :includes, [], false)
  end

  def paginated_includes(resource) do
    Extension.get_opt(resource, [:json_api], :paginated_includes, [], false)
  end

  def action_names_in_schema(resource) do
    Extension.get_opt(resource, [:json_api], :action_names_in_schema, [], false)
  end

  def base_route(resource) do
    Extension.get_opt(resource, [:json_api, :routes], :base, "/", false)
  end

  def primary_key_fields(resource) do
    Extension.get_opt(resource, [:json_api, :primary_key], :keys, [], false)
  end

  def primary_key_delimiter(resource) do
    Extension.get_opt(resource, [:json_api, :primary_key], :delimiter, [], false)
  end

  def routes(resource, domain_or_domains \\ []) do
    module =
      if is_atom(resource) do
        resource
      else
        Spark.Dsl.Extension.get_persisted(resource, :module)
      end

    domain_or_domains
    |> List.wrap()
    |> Enum.flat_map(&AshJsonApi.Domain.Info.routes/1)
    |> Enum.filter(&(&1.resource == module))
    |> Enum.concat(Extension.get_entities(resource, [:json_api, :routes]))
  end

  def include_nil_values?(resource) do
    Extension.get_opt(resource, [:json_api], :include_nil_values?, nil, true)
  end

  def default_fields(resource) do
    Extension.get_opt(resource, [:json_api], :default_fields, nil, true)
  end

  @doc "Fields to hide from generated API specifications and JSON:API responses"
  def hide_fields(resource) do
    Extension.get_opt(resource, [:json_api], :hide_fields, [], true)
  end

  @doc "Fields to show in generated API specifications and JSON:API responses. `hide_fields` takes precedence."
  def show_fields(resource) do
    Extension.get_opt(resource, [:json_api], :show_fields, nil, true)
  end

  @doc "Whether or not a given field should be exposed in JSON:API"
  def show_field?(resource, %{name: name}) do
    show_field?(resource, name)
  end

  def show_field?(resource, field) do
    hide_fields = hide_fields(resource)
    show_fields = show_fields(resource) || [field]

    field not in hide_fields and field in show_fields
  end

  @doc """
  Returns the `relationship_meta_in` config for the resource.
  """
  def relationship_meta_in(resource) do
    Extension.get_opt(resource, [:json_api], :relationship_meta_in, [], true)
  end

  @doc """
  Returns the `relationship_meta_out` config for the resource.
  """
  def relationship_meta_out(resource) do
    Extension.get_opt(resource, [:json_api], :relationship_meta_out, [], true)
  end

  @doc """
  Returns the incoming meta-to-join-attribute mapping for the given relationship name.
  """
  def relationship_meta_in_mapping(resource, relationship_name) do
    relationship_meta_in(resource)[relationship_name] || []
  end

  @doc """
  Returns the outgoing meta-to-join-attribute mapping for the given relationship name.
  """
  def relationship_meta_out_mapping(resource, relationship_name) do
    relationship_meta_out(resource)[relationship_name] || []
  end

  defp camelize(name) do
    camelized = name |> to_string() |> Macro.camelize()
    {first, rest} = String.split_at(camelized, 1)
    String.downcase(first) <> rest
  end

  defp dasherize(name) do
    name |> to_string() |> String.replace("_", "-")
  end

  @doc """
  Returns the `field_names` config for the resource: a keyword list, a 1-arity function,
  or one of the atoms `:camelize` / `:dasherize` (resolved to the corresponding function).
  """
  def field_names(resource) do
    case Extension.get_opt(resource, [:json_api], :field_names, [], true) do
      :camelize -> &camelize/1
      :dasherize -> &dasherize/1
      other -> other
    end
  end

  @doc """
  Returns the `argument_names` config for the resource: a keyword list, a 2-arity function,
  or one of the atoms `:camelize` / `:dasherize` (resolved to the corresponding function).
  """
  def argument_names(resource) do
    case Extension.get_opt(resource, [:json_api], :argument_names, [], true) do
      :camelize -> fn _action, name -> camelize(name) end
      :dasherize -> fn _action, name -> dasherize(name) end
      other -> other
    end
  end

  @doc """
  Returns the `calculation_argument_names` config for the resource: a keyword list, a 2-arity function,
  or one of the atoms `:camelize` / `:dasherize` (resolved to the corresponding function).
  """
  def calculation_argument_names(resource) do
    case Extension.get_opt(resource, [:json_api], :calculation_argument_names, [], true) do
      :camelize -> fn _calc, name -> camelize(name) end
      :dasherize -> fn _calc, name -> dasherize(name) end
      other -> other
    end
  end

  @doc """
  Converts an Ash atom field name (attribute, calculation, aggregate) to its JSON:API
  string key, applying any `field_names` mapping configured on the resource.
  """
  def field_to_json_key(resource, field_name) do
    names = field_names(resource)

    cond do
      is_function(names, 1) -> to_string(names.(field_name))
      is_list(names) -> to_string(names[field_name] || field_name)
      true -> to_string(field_name)
    end
  end

  @doc """
  Converts a JSON:API string key to an Ash atom field name, applying the reverse of any
  `field_names` mapping configured on the resource. Returns `nil` if not found.
  """
  def json_key_to_field(resource, json_key) do
    names = field_names(resource)

    all_fields =
      Ash.Resource.Info.public_attributes(resource) ++
        Ash.Resource.Info.public_calculations(resource) ++
        Ash.Resource.Info.public_aggregates(resource)

    Enum.find_value(all_fields, fn field ->
      if show_field?(resource, field.name) &&
           apply_field_name_mapping(names, field.name) == json_key do
        field.name
      end
    end)
  end

  @doc """
  Converts an Ash argument atom name to its JSON:API string key, applying any
  `argument_names` mapping configured on the resource for the given action.
  """
  def argument_to_json_key(resource, action_name, arg_name) do
    names = argument_names(resource)
    apply_argument_name_mapping(names, action_name, arg_name)
  end

  @doc """
  Returns the names a path parameter may use to refer to the given action argument.

  This is the `argument_names`-mapped JSON:API key, followed by the raw argument name
  (kept for backwards compatibility with routes written before renaming was supported).
  """
  def argument_path_param_names(resource, action_name, arg_name) do
    Enum.uniq([argument_to_json_key(resource, action_name, arg_name), to_string(arg_name)])
  end

  @doc """
  Returns true if `path_param` refers to the given action argument, honoring `argument_names`.
  """
  def path_param_matches_argument?(resource, action_name, arg_name, path_param) do
    path_param in argument_path_param_names(resource, action_name, arg_name)
  end

  @doc """
  Converts a JSON:API string key to an Ash argument atom name for the given action,
  applying the reverse of any `argument_names` mapping. Returns `nil` if not found.
  """
  def json_key_to_argument(resource, action_name, json_key) do
    names = argument_names(resource)
    action = Ash.Resource.Info.action(resource, action_name)

    if action do
      Enum.find_value(action.arguments, fn arg ->
        if apply_argument_name_mapping(names, action_name, arg.name) == json_key, do: arg.name
      end)
    end
  end

  @doc """
  Converts an Ash calculation argument atom name to its JSON:API string key, applying any
  `calculation_argument_names` mapping configured on the resource for the given calculation.
  """
  def calculation_argument_to_json_key(resource, calc_name, arg_name) do
    names = calculation_argument_names(resource)
    apply_argument_name_mapping(names, calc_name, arg_name)
  end

  @doc """
  Converts a JSON:API string key to an Ash argument atom name for the given calculation,
  applying the reverse of any `calculation_argument_names` mapping. Returns `nil` if not found.
  """
  def json_key_to_calculation_argument(resource, calc_name, json_key) do
    names = calculation_argument_names(resource)

    case Ash.Resource.Info.public_calculation(resource, calc_name) do
      %{arguments: args} ->
        Enum.find_value(args, fn arg ->
          if apply_argument_name_mapping(names, calc_name, arg.name) == json_key, do: arg.name
        end)

      nil ->
        nil
    end
  end

  @doc """
  Returns a ref transformer function suitable for the `:ref_transformer` option of
  `Ash.Filter.parse_input/3` and `Ash.Query.filter_input/3`. The returned function maps
  user-facing JSON:API field/argument names back to their internal Ash atom names using
  the resource's `field_names` and `argument_names` configuration.

  Fields hidden by `hide_fields`/`show_fields` cannot be referenced, except the fields
  that make up the JSON:API `id`, so they fail like a field that does not exist.

  ## Options

    * `:allow_hidden?` - Allow references to hidden fields. Defaults to `false`. Used for
      the filters built from a route's own path params, which may name a hidden field.
  """
  def filter_ref_transformer(opts \\ []) do
    allow_hidden? = Keyword.get(opts, :allow_hidden?, false)

    fn resource, ref ->
      case ref do
        {:calculation_argument, calc_name, arg_name} ->
          json_key_to_calculation_argument(resource, calc_name, to_string(arg_name))

        field_name ->
          json_key = to_string(field_name)

          json_key_to_field(resource, json_key) ||
            if(!allow_hidden?, do: hidden_field_ref(resource, json_key))
      end
    end
  end

  # Ash falls back to the original name when the transformer returns `nil`, which would
  # still resolve a hidden field, so a hidden field maps to a name that matches no field.
  defp hidden_field_ref(resource, json_key) do
    case Ash.Resource.Info.public_field(resource, json_key) do
      %{name: name} ->
        id_fields = Ash.Resource.Info.primary_key(resource) ++ primary_key_fields(resource)

        if !show_field?(resource, name) and name not in id_fields, do: ""

      nil ->
        nil
    end
  end

  # Applies the name mapping for a single field, returning the JSON:API string.
  @doc false
  def apply_field_name_mapping(names, field_name) when is_function(names, 1) do
    to_string(names.(field_name))
  end

  def apply_field_name_mapping(names, field_name) when is_list(names) do
    to_string(names[field_name] || field_name)
  end

  def apply_field_name_mapping(_names, field_name) do
    to_string(field_name)
  end

  # Applies the argument name mapping for a single argument, returning the JSON:API string.
  @doc false
  def apply_argument_name_mapping(names, action_name, arg_name) when is_function(names, 2) do
    to_string(names.(action_name, arg_name))
  end

  def apply_argument_name_mapping(names, action_name, arg_name) when is_list(names) do
    to_string((names[action_name] || [])[arg_name] || arg_name)
  end

  def apply_argument_name_mapping(_names, _action_name, arg_name) do
    to_string(arg_name)
  end
end
