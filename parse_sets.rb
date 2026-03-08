require 'json'

CALC_DIR = __dir__
ROOT_DIR = File.expand_path('..', CALC_DIR)

TRAINER_PARTIES_PATH = File.join(ROOT_DIR, 'src/data/trainer_parties.h')
TRAINERS_PATH = File.join(ROOT_DIR, 'src/data/trainers.h')
OPPONENTS_PATH = File.join(ROOT_DIR, 'include/constants/opponents.h')
OUTPUT_SETS_PATH = File.join(CALC_DIR, 'output/sets.json')
OUTPUT_TRAINER_ORDERS_PATH = File.join(CALC_DIR, 'output/trainer_orders.json')
OUTPUT_MONS_EXPORT_PATH = File.join(CALC_DIR, 'output/mons.json')

SHOWDOWN_DEFAULTS_DIR = File.join(CALC_DIR, 'showdown_defaults')
MOVES_BY_ID_PATH = File.join(SHOWDOWN_DEFAULTS_DIR, 'moves_by_id.json')
MONS_BY_ID_PATH = File.join(SHOWDOWN_DEFAULTS_DIR, 'mons_by_id.json')
ITEMS_BY_ID_PATH = File.join(SHOWDOWN_DEFAULTS_DIR, 'items_by_id.json')
ABILITIES_BY_ID_PATH = File.join(SHOWDOWN_DEFAULTS_DIR, 'abilities_by_id.json')

STATUS_MAP = {
  'STATUS1_BURN' => 'Burn',
  'STATUS1_PARALYSIS' => 'Paralysis',
  'STATUS1_POISON' => 'Poisoned',
  'STATUS1_SLEEP' => 'Asleep'
}.freeze

SPECIES_TOKEN_REPLACEMENTS = {
  '_ALOLAN' => '_ALOLA',
  '_GALARIAN' => '_GALAR',
  '_HISUIAN' => '_HISUI',
  '_PALDEAN' => '_PALDEA',
  '_CROWNED_SWORD' => '_CROWNED',
  '_CROWNED_SHIELD' => '_CROWNED',
  '_RAPID_STRIKE_STYLE' => '_RAPID_STRIKE',
  '_AQUA_BREED' => '_AQUA',
  '_BLAZE_BREED' => '_BLAZE',
  '_POWER_CONSTRUCT' => '',
  '_MASK' => '',
  '_PLUMAGE' => '',
  '_ACTIVE' => '',
  '_ETERNAL_FLOWER' => '_ETERNAL',
  '_CORE_' => '_',
  '_ICE_RIDER' => '_ICE',
  '_SHADOW_RIDER' => '_SHADOW'
}.freeze

SPECIES_ID_ALIASES = {
  'AEGISLASH' => 'aegislashshield',
  'DARMANITAN_ZEN_MODE' => 'darmanitanzen',
  'DARMANITAN_ZEN_MODE_GALARIAN' => 'darmanitangalarzen',
  'GENESECT_DOUSE_DRIVE' => 'genesectdouse',
  'GENESECT_SHOCK_DRIVE' => 'genesectshock',
  'GRENINJA_BATTLE_BOND' => 'greninjaash',
  'MINIOR_CORE_RED' => 'minior',
  'MINIOR_CORE_ORANGE' => 'minior',
  'MINIOR_CORE_BLUE' => 'minior',
  'PIKACHU_PARTNER_CAP' => 'pikachu',
  'SAWSBUCK_AUTUMN' => 'sawsbuck',
  'SAWSBUCK_SUMMER' => 'sawsbuck',
  'TATSUGIRI_STRETCHY' => 'tatsugiri',
  'TATSUGIRI_DROOPY' => 'tatsugiri',
  'TAUROS_PALDEAN' => 'taurospaldeacombat',
  'VIVILLON_POLAR' => 'vivillon',
  'WORMADAM_SANDY_CLOAK' => 'wormadamsandy',
  'WORMADAM_TRASH_CLOAK' => 'wormadamtrash',
  'ZYGARDE_50_POWER_CONSTRUCT' => 'zygarde'
}.freeze

ABILITY_ID_ALIASES = {
  'AS_ONE_ICE_RIDER' => 'asoneglastrier',
  'AS_ONE_SHADOW_RIDER' => 'asonespectrier'
}.freeze

ROOT_ACADEMY_REMATCH_TRAINER_TOKENS = {
  1 => 'TRAINER_CALVIN_2',
  2 => 'TRAINER_CALVIN_3',
  3 => 'TRAINER_CALVIN_4',
  4 => 'TRAINER_CALVIN_5'
}.freeze

ROOT_ACADEMY_SYNTHETIC_ORDER_ID_BASE = 5000

ITEM_OR_MOVE_TRANSFORMATIONS = {
  'Dialga' => ['Adamant Orb', 'Dialga-Primal'],
  'Palkia' => ['Lustrous Orb', 'Palkia-Primal'],
  'Groudon' => ['Red Orb', 'Groudon-Primal'],
  'Kyogre' => ['Blue Orb', 'Kyogre-Primal'],
  'Zamazenta' => ['Rusted Shield', 'Zamazenta-Crowned'],
  'Zacian' => ['Rusted Sword', 'Zacian-Crowned'],
  'Rayquaza' => [nil, 'Rayquaza-Mega']
}.freeze

MANUAL_SPECIES_NAME_SUBSTITUTIONS = {
  'pikachucosplay' => 'Pikachu-Cosplay',
  'pikachurockstar' => 'Pikachu-Rock-Star',
  'pikachubelle' => 'Pikachu-Belle',
  'pikachupopstar' => 'Pikachu-Pop-Star',
  'pikachuphd' => 'Pikachu-Phd',
  'pikachulibre' => 'Pikachu-Libre',
  'darmanitanzengalarian' => 'Darmanitan-Zen-Galar',
  'mausholdfamilyof' => 'Mousehold-Four',
  'floetteeternalmega' => 'Floette-Mega',
  'zygardecompletemega' => 'Zygarde-Mega',
  'tatsugiridroopymega' => 'Tatsugiri-Mega',
  'tatsugiristretchymega' => 'Tatsugiri-Mega'
}.freeze

def load_json(path)
  JSON.parse(File.read(path))
end

def load_optional_json(path)
  return nil unless File.exist?(path)

  JSON.parse(File.read(path))
end

def normalize_id(raw)
  raw.to_s.downcase.gsub(/[^a-z0-9]/, '')
end

def fallback_name(raw)
  raw.to_s.split('_').map(&:capitalize).join(' ')
end

def substitute_species_name(species_name)
  return nil if species_name.nil?

  MANUAL_SPECIES_NAME_SUBSTITUTIONS[normalize_id(species_name)] || species_name
end

def resolve_lookup_name(lookup, raw_token, aliases: {}, replacements: {})
  return nil if raw_token.nil? || raw_token == 'NONE'

  if aliases.key?(raw_token)
    entry = lookup[aliases[raw_token]]
    return entry['name'] if entry && entry['name']
  end

  candidate_tokens = [raw_token]
  unless replacements.empty?
    transformed = raw_token.dup
    replacements.each do |from, to|
      transformed = transformed.gsub(from, to)
    end
    candidate_tokens << transformed unless transformed == raw_token
  end

  candidate_ids = []
  candidate_tokens.each do |candidate_token|
    candidate_ids << normalize_id(candidate_token)

    # Common trainer constant aliases that map to showdown base ids.
    candidate_ids << normalize_id(candidate_token.sub(/_M$/, '')) if candidate_token.end_with?('_M')
    if candidate_token.end_with?('_FEMALE')
      candidate_ids << normalize_id(candidate_token.sub(/_FEMALE$/, '_F'))
    end
    candidate_ids << normalize_id(candidate_token.sub(/_MALE$/, '')) if candidate_token.end_with?('_MALE')
  end

  candidate_ids.uniq.each do |candidate_id|
    entry = lookup[candidate_id]
    return entry['name'] if entry && entry['name']
  end

  fallback_name(raw_token)
end

def parse_ivs(line)
  match = line.match(/\.iv\s*=\s*TRAINER_PARTY_IVS\(([^)]+)\)/)
  return nil unless match

  values = match[1].split(',').map { |value| value.strip.to_i }
  return nil unless values.length == 6

  hp, at, df, sp, sa, sd = values

  {
    'hp' => hp,
    'at' => at,
    'df' => df,
    'sa' => sa,
    'sd' => sd,
    'sp' => sp
  }
end

def parse_nature(line)
  wrapped = line.match(/\.nature\s*=\s*TRAINER_PARTY_NATURE\(NATURE_([A-Z0-9_]+)\)/)
  direct = line.match(/\.nature\s*=\s*NATURE_([A-Z0-9_]+)/)

  token = wrapped&.[](1) || direct&.[](1)
  return nil unless token

  fallback_name(token)
end

def parse_status(line)
  match = line.match(/\.status\s*=\s*(STATUS1_[A-Z0-9_]+(?:\(\d+\))?)/)
  return nil unless match

  status_token = match[1]
  return 'Asleep' if status_token.start_with?('STATUS1_SLEEP_TURN(')

  STATUS_MAP[status_token]
end

def default_ivs
  {
    'hp' => 0,
    'at' => 0,
    'df' => 0,
    'sa' => 0,
    'sd' => 0,
    'sp' => 0
  }
end

def build_set_name(level, trainer_name, location, existing_sets)
  stars = ''

  loop do
    set_name = "Lvl #{level}#{stars} #{trainer_name} |#{location}|"
    return set_name unless existing_sets.key?(set_name)

    stars += '*'
  end
end

def build_trainer_orders(trainer_ids)
  return {} if trainer_ids.empty?

  trainer_ids.each_with_index.with_object({}) do |(trainer_id, index), orders|
    previous_trainer_id = trainer_ids[(index - 1) % trainer_ids.length]
    next_trainer_id = trainer_ids[(index + 1) % trainer_ids.length]

    orders[trainer_id.to_s] = {
      'id' => trainer_id,
      'next' => next_trainer_id,
      'prev' => previous_trainer_id
    }
  end
end

def apply_manual_trainer_order_adjustment(trainer_ids, first_trainer_id, second_trainer_id)
  return trainer_ids if first_trainer_id.nil? || second_trainer_id.nil?

  adjusted_ids = trainer_ids.dup
  adjusted_ids.delete(first_trainer_id)
  adjusted_ids.delete(second_trainer_id)

  [first_trainer_id, second_trainer_id] + adjusted_ids
end

def resolve_trainer_order_id(trainer_name, trainer_id)
  match = trainer_name.match(/^Root Academy Trainer #([1-4]) Slot([1-3])$/)
  return trainer_id unless match

  trainer_number = match[1].to_i
  slot_number = match[2].to_i
  return trainer_id unless (1..4).cover?(trainer_number) && (2..3).cover?(slot_number)

  ROOT_ACADEMY_SYNTHETIC_ORDER_ID_BASE + ((trainer_number - 1) * 2) + (slot_number - 2)
end

def format_is_double_battle_merge?(format)
  format.to_s.strip.casecmp?('Double Battle')
end

def record_party_entry(party_context, species_name, set_name)
  return if party_context.nil? || species_name.nil? || set_name.nil?

  party_context[:entries] << {
    species_name: species_name,
    set_name: set_name
  }
end

def merge_party_set_names!(formatted_sets, party_record, merged_trainer_name)
  return if party_record.nil?

  updated_entries = []

  party_record[:entries].each do |entry|
    species_name = entry[:species_name]
    previous_set_name = entry[:set_name]
    species_sets = formatted_sets[species_name]
    next if species_sets.nil?

    set_data = species_sets.delete(previous_set_name)
    next if set_data.nil?

    set_data['battle_type'] = 'Doubles'

    level = set_data['level']
    updated_set_name = build_set_name(level, merged_trainer_name, party_record[:location], species_sets)
    species_sets[updated_set_name] = set_data

    updated_entries << {
      species_name: species_name,
      set_name: updated_set_name
    }
  end

  party_record[:entries] = updated_entries
  party_record[:trainer_display_name] = merged_trainer_name
end

def build_trainer_id_map
  trainer_id_map = {}

  File.foreach(OPPONENTS_PATH) do |line|
    next unless (match = line.match(/^#define\s+(TRAINER_[A-Z0-9_]+)\s+(\d+)\b/))

    trainer_id_map[match[1]] = match[2].to_i
  end

  trainer_id_map
end

def build_lookup_by_name(lookup_by_id)
  lookup_by_id.each_value.with_object({}) do |entry, by_name|
    name = entry['name']
    next if name.nil?

    by_name[name] ||= entry
  end
end

def build_mons_gender_lookup(mons_export)
  return nil unless mons_export.is_a?(Hash)

  by_normalized_name = {}
  mons_export.each do |species_name, species_data|
    by_normalized_name[normalize_id(species_name)] ||= species_data
  end

  {
    by_name: mons_export,
    by_normalized_name: by_normalized_name
  }
end

def resolve_species_gender_ratio(species_name, mons_gender_lookup)
  return nil if mons_gender_lookup.nil? || species_name.nil?

  species_data = mons_gender_lookup[:by_name][species_name]
  if species_data.nil?
    species_data = mons_gender_lookup[:by_normalized_name][normalize_id(species_name)]
  end
  return nil if species_data.nil?

  gender_ratio = species_data['genderRatio']
  return nil if gender_ratio.nil?

  gender_ratio.to_i
end

def resolve_set_gender(species_name, trainer_gender, mons_gender_lookup)
  gender_ratio = resolve_species_gender_ratio(species_name, mons_gender_lookup)
  return nil if gender_ratio.nil?
  return nil if gender_ratio == 101

  return 'Male' if gender_ratio <= 49
  return 'Female' if gender_ratio > 50

  trainer_gender == 'Female' ? 'Female' : 'Male'
end

def ordered_abilities(species_entry)
  return [] unless species_entry.is_a?(Hash)

  ability_map = species_entry['abilities']
  return [] unless ability_map.is_a?(Hash)

  ability_map
    .sort_by { |slot, _| slot == 'H' ? 99 : slot.to_i }
    .map(&:last)
end

def resolve_mega_species_name(species_name, item_name, items_by_name, mons_by_name)
  return nil if item_name.nil?

  item_entry = items_by_name[item_name]
  return nil unless item_entry.is_a?(Hash)

  mega_base_species = item_entry['megaEvolves']
  return nil if mega_base_species.nil? || mega_base_species.empty?

  source_entry = mons_by_name[species_name]
  source_base_species = source_entry&.fetch('baseSpecies', nil) || species_name
  return nil unless source_base_species == mega_base_species || species_name == mega_base_species

  suffix_match = item_name.match(/ite\s+([A-Za-z])$/)
  mega_species_name = if suffix_match
                        "#{mega_base_species}-Mega-#{suffix_match[1].upcase}"
                      else
                        "#{mega_base_species}-Mega"
                      end
  return mega_species_name if mons_by_name.key?(mega_species_name)

  fallback_species_name = "#{species_name}-Mega"
  return fallback_species_name if mons_by_name.key?(fallback_species_name)

  nil
end

def resolve_item_or_move_transform_species_name(species_name, item_name, moves)
  transform_rule = ITEM_OR_MOVE_TRANSFORMATIONS[species_name]
  return nil if transform_rule.nil?

  trigger_item, transformed_species_name = transform_rule

  if species_name == 'Rayquaza'
    return transformed_species_name if moves.include?('Dragon Ascent')
    return nil
  end

  return transformed_species_name if item_name == trigger_item

  nil
end

def resolve_transformed_ability(source_species_name, transformed_species_name, source_set_data, mons_by_name)
  transformed_entry = mons_by_name[transformed_species_name]
  transformed_abilities = ordered_abilities(transformed_entry)
  return nil if transformed_abilities.empty?

  source_entry = mons_by_name[source_species_name]
  source_abilities = ordered_abilities(source_entry)
  source_ability_name = source_set_data['ability']

  if !source_ability_name.nil? && !source_abilities.empty?
    source_index = source_abilities.index(source_ability_name)
    if !source_index.nil? && !transformed_abilities[source_index].nil?
      return transformed_abilities[source_index]
    end
  end

  transformed_abilities.first
end

def add_transformed_set(formatted_sets, source_species_name, transformed_species_name, set_name, source_set_data, mons_by_name, trainer_gender, mons_gender_lookup)
  return if transformed_species_name.nil?

  transformed_entry = mons_by_name[transformed_species_name]
  return nil if transformed_entry.nil?

  output_transformed_species_name = substitute_species_name(transformed_species_name)
  formatted_sets[output_transformed_species_name] ||= {}
  transformed_set_data = source_set_data.clone
  transformed_set_data['sub_index'] = 6

  transformed_ability = resolve_transformed_ability(
    source_species_name,
    transformed_species_name,
    source_set_data,
    mons_by_name
  )
  transformed_set_data['ability'] = transformed_ability unless transformed_ability.nil?

  transformed_gender = resolve_set_gender(output_transformed_species_name, trainer_gender, mons_gender_lookup)
  if transformed_gender.nil?
    transformed_set_data.delete('gender')
  else
    transformed_set_data['gender'] = transformed_gender
  end

  formatted_sets[output_transformed_species_name][set_name] = transformed_set_data
  output_transformed_species_name
end

def build_party_to_tr_ids_map(trainer_id_map)
  party_to_tr_ids = Hash.new { |hash, key| hash[key] = [] }
  in_trainers_table = false
  current_tr_id = nil

  File.foreach(TRAINERS_PATH) do |line|
    stripped = line.strip

    unless in_trainers_table
      in_trainers_table = true if stripped == 'const struct Trainer gTrainers[] = {'
      next
    end

    break if stripped == '};'

    if (trainer_entry = stripped.match(/^\[(TRAINER_[A-Z0-9_]+)\]\s*=/))
      current_tr_id = trainer_id_map[trainer_entry[1]]
      next
    end

    next if current_tr_id.nil?

    if (wrapped_party = stripped.match(/\.party\s*=\s*[A-Z0-9_]+\(\s*(sParty_[A-Za-z0-9_]+)\s*\)/))
      party_to_tr_ids[wrapped_party[1]] << current_tr_id
    elsif (direct_party = stripped.match(/\.party\s*=\s*(sParty_[A-Za-z0-9_]+)/))
      party_to_tr_ids[direct_party[1]] << current_tr_id
    end
  end

  party_to_tr_ids.transform_values { |ids| ids.uniq.sort }
end

def build_trainer_gender_map(trainer_id_map)
  trainer_gender_map = {}
  in_trainers_table = false
  current_tr_id = nil

  File.foreach(TRAINERS_PATH) do |line|
    stripped = line.strip

    unless in_trainers_table
      in_trainers_table = true if stripped == 'const struct Trainer gTrainers[] = {'
      next
    end

    break if stripped == '};'

    if (trainer_entry = stripped.match(/^\[(TRAINER_[A-Z0-9_]+)\]\s*=/))
      current_tr_id = trainer_id_map[trainer_entry[1]]
      trainer_gender_map[current_tr_id] = 'Male' unless current_tr_id.nil?
      next
    end

    next if current_tr_id.nil?

    next unless (encounter_music = stripped.match(/\.encounterMusic_gender\s*=\s*([^,]+)/))

    encounter_flags = encounter_music[1]
    if encounter_flags.include?('F_TRAINER_FEMALE') || encounter_flags.include?('TRAINER_ENCOUNTER_MUSIC_FEMALE')
      trainer_gender_map[current_tr_id] = 'Female'
    else
      trainer_gender_map[current_tr_id] = 'Male'
    end
  end

  trainer_gender_map
end

def resolve_root_academy_metadata(trainer_name, trainer_id_map)
  match = trainer_name.match(/^Root Academy Trainer #([1-4]) Slot([1-3])$/)
  return nil unless match

  trainer_number = match[1].to_i
  slot_number = match[2].to_i
  rematch_trainer_token = ROOT_ACADEMY_REMATCH_TRAINER_TOKENS[trainer_number]
  return nil if rematch_trainer_token.nil?

  tr_id = trainer_id_map[rematch_trainer_token]
  return nil if tr_id.nil?

  {
    tr_id: tr_id,
    slot: slot_number
  }
end

def resolve_party_metadata(party_identifier, trainer_name, party_to_tr_ids, trainer_id_map)
  alt_tr_ids = party_to_tr_ids[party_identifier]
  alt_tr_ids = nil if alt_tr_ids.nil? || alt_tr_ids.length <= 1

  root_academy_metadata = resolve_root_academy_metadata(trainer_name, trainer_id_map)
  unless root_academy_metadata.nil?
    root_academy_metadata[:alt_tr_ids] = alt_tr_ids unless alt_tr_ids.nil?
    return root_academy_metadata
  end

  party_ids = party_to_tr_ids[party_identifier]

  {
    tr_id: party_ids&.first,
    slot: nil,
    alt_tr_ids: alt_tr_ids
  }
end

def generate_sets
  moves_by_id = load_json(MOVES_BY_ID_PATH)
  mons_by_id = load_json(MONS_BY_ID_PATH)
  items_by_id = load_json(ITEMS_BY_ID_PATH)
  abilities_by_id = load_json(ABILITIES_BY_ID_PATH)
  mons_export = load_optional_json(OUTPUT_MONS_EXPORT_PATH)
  mons_gender_lookup = build_mons_gender_lookup(mons_export)
  mons_by_name = build_lookup_by_name(mons_by_id)
  items_by_name = build_lookup_by_name(items_by_id)
  trainer_id_map = build_trainer_id_map
  trainer_gender_map = build_trainer_gender_map(trainer_id_map)
  party_to_tr_ids = build_party_to_tr_ids_map(trainer_id_map)

  formatted_sets = {}

  current_location = nil
  pending_trainer_name = nil
  pending_trainer_pic = nil
  pending_format = nil

  in_party = false
  in_mon = false

  trainer_ids_by_appearance = []
  seen_trainer_ids = {}
  route_103_rival_brendan_tr_id = nil
  root_academy_first_slot_tr_id = nil

  previous_party_record = nil
  party_context = nil
  mon = nil

  File.foreach(TRAINER_PARTIES_PATH) do |line|
    stripped = line.strip
    break if stripped.start_with?('//TODO: Others')

    unless in_party
      if (location_match = stripped.match(%r{^//Location:\s*(.+)$}))
        current_location = location_match[1].strip
        next
      end

      if (trainer_match = stripped.match(%r{^//Trainer:\s*(.+)$}))
        pending_trainer_name = trainer_match[1].strip
        pending_trainer_pic = nil
        pending_format = nil
        next
      end

      if (pic_match = stripped.match(%r{^//Pic:\s*(.+)$}))
        pending_trainer_pic = pic_match[1].strip
        next
      end

      if (format_match = stripped.match(%r{^//Format:\s*(.+)$}))
        pending_format = format_match[1].strip
        next
      end

      party_start = stripped.match(/^static const struct TrainerMon\s+(\w+)\[\]\s*=\s*\{$/)
      next unless party_start
      party_identifier = party_start[1]
      trainer_name = pending_trainer_name || 'Unknown Trainer'

      merged_double_battle = format_is_double_battle_merge?(pending_format) && !previous_party_record.nil?
      trainer_display_name = trainer_name
      if merged_double_battle
        trainer_display_name = "#{previous_party_record[:trainer_display_name]} & #{trainer_name}"
        merge_party_set_names!(formatted_sets, previous_party_record, trainer_display_name)
      end

      party_context = {
        party_identifier: party_identifier,
        trainer_name: trainer_name,
        trainer_display_name: trainer_display_name,
        location: current_location || 'Unknown Location',
        battle_type: merged_double_battle || pending_format&.match?(/double/i) ? 'Doubles' : 'Singles',
        sub_index: 0,
        entries: []
      }

      party_metadata = resolve_party_metadata(
        party_identifier,
        pending_trainer_name || 'Unknown Trainer',
        party_to_tr_ids,
        trainer_id_map
      )
      party_context[:tr_id] = party_metadata[:tr_id]
      party_context[:slot] = party_metadata[:slot]
      party_context[:alt_tr_ids] = party_metadata[:alt_tr_ids]
      party_context[:trainer_gender] = trainer_gender_map[party_context[:tr_id]] || 'Male'

      trainer_id = party_context[:tr_id]
      trainer_order_id = resolve_trainer_order_id(trainer_name, trainer_id)
      party_context[:synth_id] = trainer_order_id != trainer_id ? trainer_order_id : nil
      if !trainer_order_id.nil? && !seen_trainer_ids[trainer_order_id]
        trainer_ids_by_appearance << trainer_order_id
        seen_trainer_ids[trainer_order_id] = true
      end

      if route_103_rival_brendan_tr_id.nil? &&
         party_context[:location] == 'Route 103' &&
         trainer_name == 'Route 103 Rival' &&
         pending_trainer_pic == 'Brendan' &&
         !trainer_order_id.nil?
        route_103_rival_brendan_tr_id = trainer_order_id
      end

      if root_academy_first_slot_tr_id.nil? &&
         party_context[:location] == 'Root Academy' &&
         trainer_name == 'Root Academy Trainer #1 Slot1' &&
         !trainer_order_id.nil?
        root_academy_first_slot_tr_id = trainer_order_id
      end

      in_party = true
      next
    end

    if in_mon
      if (ivs = parse_ivs(stripped))
        mon['ivs'] = ivs
      elsif (moves_match = stripped.match(/\.moves\s*=\s*\{([^}]*)\}/))
        mon['moves'] = moves_match[1].scan(/MOVE_([A-Z0-9_]+)/).flatten.reject { |move| move == 'NONE' }.map do |move_token|
          resolve_lookup_name(moves_by_id, move_token)
        end
      elsif (species_match = stripped.match(/\.species\s*=\s*SPECIES_([A-Z0-9_]+)/))
        mon['species'] = resolve_lookup_name(
          mons_by_id,
          species_match[1],
          aliases: SPECIES_ID_ALIASES,
          replacements: SPECIES_TOKEN_REPLACEMENTS
        )
      elsif (item_match = stripped.match(/\.heldItem\s*=\s*ITEM_([A-Z0-9_]+)/))
        mon['item'] = resolve_lookup_name(items_by_id, item_match[1])
      elsif (ability_match = stripped.match(/\.ability\s*=\s*ABILITY_([A-Z0-9_]+)/))
        mon['ability'] = resolve_lookup_name(abilities_by_id, ability_match[1], aliases: ABILITY_ID_ALIASES)
      elsif (level_match = stripped.match(/\.lvl\s*=\s*(\d+)/))
        mon['level'] = level_match[1].to_i
      elsif (nature = parse_nature(stripped))
        mon['nature'] = nature
      elsif (status = parse_status(stripped))
        mon['status'] = status
      elsif (predamage_match = stripped.match(/\.predamage\s*=\s*(\d+)/))
        mon['predamage'] = predamage_match[1].to_i
      elsif stripped.match?(/^},?$/)
        species_name = mon['species']
        output_species_name = substitute_species_name(species_name)
        level = mon['level']

        unless species_name.nil? || level.nil?
          formatted_sets[output_species_name] ||= {}
          set_name = build_set_name(level, party_context[:trainer_display_name], party_context[:location], formatted_sets[output_species_name])

          set_data = {
            'ivs' => mon['ivs'],
            'item' => mon['item'],
            'level' => level,
            'nature' => mon['nature'],
            'battle_type' => party_context[:battle_type],
            'moves' => mon['moves'],
            'sub_index' => party_context[:sub_index],
            'tr_id' => party_context[:tr_id]
          }
          set_data['slot'] = party_context[:slot] unless party_context[:slot].nil?
          set_data['synthId'] = party_context[:synth_id] unless party_context[:synth_id].nil?
          set_data['alt_tr_ids'] = party_context[:alt_tr_ids] unless party_context[:alt_tr_ids].nil?

          set_data['ability'] = mon['ability'] if mon.key?('ability')
          set_data['status'] = mon['status'] if mon.key?('status')
          set_data['predamage'] = mon['predamage'] if mon.key?('predamage')
          set_gender = resolve_set_gender(output_species_name, party_context[:trainer_gender], mons_gender_lookup)
          set_data['gender'] = set_gender unless set_gender.nil?

          formatted_sets[output_species_name][set_name] = set_data
          record_party_entry(party_context, output_species_name, set_name)

          transformed_species_names = []
          mega_species_name = resolve_mega_species_name(species_name, set_data['item'], items_by_name, mons_by_name)
          transformed_species_names << mega_species_name unless mega_species_name.nil?

          item_or_move_transform_species_name = resolve_item_or_move_transform_species_name(
            species_name,
            set_data['item'],
            set_data['moves']
          )
          transformed_species_names << item_or_move_transform_species_name unless item_or_move_transform_species_name.nil?

          transformed_species_names.uniq.each do |transformed_species_name|
            output_transformed_species_name = add_transformed_set(
              formatted_sets,
              species_name,
              transformed_species_name,
              set_name,
              set_data,
              mons_by_name,
              party_context[:trainer_gender],
              mons_gender_lookup
            )
            record_party_entry(party_context, output_transformed_species_name, set_name)
          end
        end

        party_context[:sub_index] += 1
        in_mon = false
        mon = nil
      end

      next
    end

    if stripped == '{'
      mon = {
        'ivs' => default_ivs,
        'item' => nil,
        'level' => nil,
        'nature' => 'Hardy',
        'moves' => []
      }
      in_mon = true
      next
    end

    if stripped == '};'
      in_party = false
      previous_party_record = {
        trainer_display_name: party_context[:trainer_display_name],
        location: party_context[:location],
        entries: party_context[:entries]
      }
      party_context = nil
      next
    end
  end

  adjusted_trainer_ids = apply_manual_trainer_order_adjustment(
    trainer_ids_by_appearance,
    route_103_rival_brendan_tr_id,
    root_academy_first_slot_tr_id
  )
  trainer_orders = build_trainer_orders(adjusted_trainer_ids)

  File.write(OUTPUT_SETS_PATH, JSON.pretty_generate(formatted_sets))
  File.write(OUTPUT_TRAINER_ORDERS_PATH, JSON.pretty_generate(trainer_orders))
end

generate_sets
