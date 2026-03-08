require 'json'
require_relative 'helpers'
require 'pry'

evo_items = {}

SPECIES_TOKEN_REPLACEMENTS = {
  'alolan' => 'alola',
  'galarian' => 'galar',
  'hisuian' => 'hisui',
  'paldean' => 'paldea',
  'crownedsword' => 'crowned',
  'crownedshield' => 'crowned',
  'rapidstrikestyle' => 'rapidstrike',
  'aquabreed' => 'aqua',
  'blazebreed' => 'blaze',
  'powerconstruct' => '',
  'mask' => '',
  'plumage' => '',
  'active' => '',
  'eternalflower' => 'eternal',
  'icerider' => 'ice',
  'shadowrider' => 'shadow'
}.freeze

SPECIES_ID_ALIASES = {
  'aegislash' => 'aegislashshield',
  'darmanitanzenmode' => 'darmanitanzen',
  'darmanitanzenmodegalarian' => 'darmanitangalarzen',
  'genesectdousedrive' => 'genesectdouse',
  'genesectshockdrive' => 'genesectshock',
  'greninjabattlebond' => 'greninjaash',
  'miniorcorered' => 'minior',
  'miniorcoreorange' => 'minior',
  'miniorcoreblue' => 'minior',
  'pikachupartnercap' => 'pikachu',
  'sawsbuckautumn' => 'sawsbuck',
  'sawsbucksummer' => 'sawsbuck',
  'tatsugiristretchy' => 'tatsugiri',
  'tatsugiridroopy' => 'tatsugiri',
  'taurospaldean' => 'taurospaldeacombat',
  'vivillonpolar' => 'vivillon',
  'wormadamsandycloak' => 'wormadamsandy',
  'wormadamtrashcloak' => 'wormadamtrash',
  'zygarde50powerconstruct' => 'zygarde'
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

def normalize_id(raw)
  raw.to_s.downcase.gsub(/[^a-z0-9]/, '')
end

def substitute_species_name(species_name)
  return nil if species_name.nil?

  MANUAL_SPECIES_NAME_SUBSTITUTIONS[normalize_id(species_name)] || species_name
end

def resolve_species_name(mons_by_id, species_name)
  species_id = normalize_id(species_name)
  manual_name = MANUAL_SPECIES_NAME_SUBSTITUTIONS[species_id]
  return manual_name unless manual_name.nil?

  if SPECIES_ID_ALIASES.key?(species_id)
    alias_entry = mons_by_id[SPECIES_ID_ALIASES[species_id]]
    return substitute_species_name(alias_entry['name']) if alias_entry && alias_entry['name']
  end

  candidates = [species_id]
  transformed = species_id.dup
  SPECIES_TOKEN_REPLACEMENTS.each do |from, to|
    transformed = transformed.gsub(from, to)
  end
  candidates << transformed unless transformed == species_id

  candidates.uniq.each do |candidate_id|
    entry = mons_by_id[candidate_id]
    return substitute_species_name(entry['name']) if entry && entry['name']
  end

  nil
end

def parse_gender_ratio(value)
  return nil if value.nil?

  stripped = value.strip
  if (match = stripped.match(/PERCENT_FEMALE\((\d+)\)/))
    return match[1].to_i
  end

  return 101 if stripped == 'MON_GENDERLESS'
  return 100 if stripped == 'MON_FEMALE'
  return 0 if stripped == 'MON_MALE'

  nil
end

def fallback_gender_ratio_from_showdown_entry(showdown_entry)
  return nil unless showdown_entry.is_a?(Hash)

  case showdown_entry['gender']
  when 'M'
    0
  when 'F'
    100
  when 'N'
    101
  else
    50
  end
end

def backfill_missing_base_data!(em_mons, mons_by_id)
  missing_species = []
  stat_key_map = {
    'hp' => 'hp',
    'atk' => 'at',
    'def' => 'df',
    'spa' => 'sa',
    'spd' => 'sd',
    'spe' => 'sp'
  }.freeze

  em_mons.each do |species_name, species_data|
    next unless species_data.is_a?(Hash)
    next unless species_data['bs'].is_a?(Hash) && species_data['bs'].empty?

    lookup_id = normalize_id(species_name)
    lookup_entry = mons_by_id[lookup_id]

    if lookup_entry.nil?
      missing_species << species_name
      puts "Could not backfill stats/types for #{species_name} (normalized id: #{lookup_id})"
      next
    end

    base_stats = lookup_entry['baseStats']
    types = lookup_entry['types']

    if base_stats.is_a?(Hash) && !base_stats.empty?
      species_data['bs'] = stat_key_map.each_with_object({}) do |(source_key, target_key), remapped|
        remapped[target_key] = base_stats[source_key] unless base_stats[source_key].nil?
      end
    end

    species_data['types'] = types.dup if types.is_a?(Array) && !types.empty?
  end

  puts "Backfill misses: #{missing_species.length}"
end


# if File.exist?("../src/data/pokemon/level_up_learnsets.h")
  learnset_file = File.readlines("../src/data/pokemon/level_up_learnsets.h")
# else
#   learnset_file = []
#   (1..9).each do |n|
#     learnset_file += File.readlines("../src/data/pokemon/level_up_learnsets/gen_#{n}.h")
#   end
# end

tm_file = File.readlines("../src/data/pokemon/teachable_learnsets.h")
eggmoves_file = File.readlines("../src/data/pokemon/egg_moves.h")


mons_by_id = JSON.parse(File.read("showdown_defaults/mons_by_id.json"))
em_mons = {}
em_tms = {}

current_pok = ""


# Initialize pokemon entry and add learnset data
learnset_file.each_with_index do |line, i|
	if line[0..5] == "static"
		current_pok = line.split("Move s")[1].split("Level")[0].downcase


    current_pok = species_sub(current_pok, true)
    em_mons[current_pok] = {}
    em_mons[current_pok]["learnset_info"] = {}
    em_mons[current_pok]["learnset_info"]["learnset"] = []
	end

  if line.include?("LEVEL_UP_MOVE") && !line.include?("#define")
    lvl_learned = line.split("(")[1].split(",")[0]
    move_name =   line.split("MOVE_")[1][0..-4].split("_").map {|m| m.downcase.capitalize }.join(" ")
    em_mons[current_pok]["learnset_info"]["learnset"] << [lvl_learned.to_i, showdown_subs(move_name)]
  end
end




# Add tm data
tm_file.each_with_index do |line, i|
  if line[0..5] == "static"
    current_pok = line.split("u16 s")[1].split("Teachable")[0].downcase

    current_pok = species_sub(current_pok, true)



    # handle male forms
    begin
      em_mons[current_pok]["learnset_info"]["tms"] = []
    rescue
      current_pok = current_pok + "m"

      if !em_mons[current_pok]
        p "No mon info found for #{current_pok} while adding tm moves"
        break
      else
        em_mons[current_pok]["learnset_info"]["tms"] = []
      end
    end
  end

  if line.include?("MOVE_") && !line.downcase.include?("unavailable") && !line.match(/^\/\//)
    move_name = line.split("MOVE_")[1][0..-3].split("_").map {|m| m.downcase.capitalize }.join(" ")
    em_mons[current_pok]["learnset_info"]["tms"] << showdown_subs(move_name)
  end
end


# add eggmove data
eggmoves_file.each_with_index do |line, i|
  if line[0..5] == "static"
    current_pok = line.split("u16 s")[1].split("EggMove")[0].downcase
    current_pok = species_sub(current_pok, true)
    
    # handle male forms
    begin
      em_mons[current_pok]["learnset_info"]["egg"] = []
    rescue
      current_pok = current_pok + "m"
      if !em_mons[current_pok]
        p "No mon info found for #{current_pok} while adding egg moves"
        break
      else
        em_mons[current_pok]["learnset_info"]["egg"] = []
      end
    end
  end

  if line.include?("MOVE_") && !line.downcase.include?("unavailable")
    move_name = line.split("MOVE_")[1][0..-3].split("_").map {|m| m.downcase.capitalize }.join(" ")
    em_mons[current_pok]["learnset_info"]["egg"] << showdown_subs(move_name) if  em_mons[current_pok]
  end

end


growths = {}
growths["GROWTH_MEDIUM_FAST"] = 0
growths["GROWTH_ERRATIC"] = 1
growths["GROWTH_FLUCTUATING"] = 2
growths["GROWTH_MEDIUM_SLOW"] = 3
growths["GROWTH_FAST"] = 4
growths["GROWTH_SLOW"] = 5
possible_base_form = ""



type_defs = {}



var_definitions = {}

# Add personal data




poks = File.read("../src/data/pokemon/species_info.h").split("\n")[18..-1] # Skip first few lines

poks.each_with_index do |line, i|

  # store any defined variable names
  if line.include?("#define")
    var_name = line.strip.split(" ")[1]
    definition = line.strip.split(" ")[2..-1].join(" ")
    var_definitions[var_name] = definition
  end

  if line.include?("[SPECIES_")
    possible_base_form = line.split("[SPECIES_")[1].split("]")[0].downcase.split("_")[0..-2].join("_").gsub("_", "")

    current_pok = species_sub(line.split("[SPECIES_")[1].split("]")[0]).downcase.gsub("_", "")

    em_mons[current_pok] ||= {}
    em_mons[current_pok]["bs"] = {}
    em_mons[current_pok]["evos"] = []
  end

  if line.include?("_SPECIES_INFO") && line.include?("#define")
    current_pok = species_sub(line.split("#define ")[1].split("_SPECIES_INFO")[0]).downcase.gsub("_", "")


    em_mons[current_pok] ||= {}
    em_mons[current_pok]["bs"] = {}
    em_mons[current_pok]["evos"] = []
  end

  if line.include?("_MISC_INFO") && line.include?("#define")
    current_pok = species_sub(line.split("#define ")[1].split("_MISC_INFO")[0]).downcase.gsub("_", "")
    em_mons[current_pok] ||= {}
    em_mons[current_pok]["bs"] = {}
    em_mons[current_pok]["evos"] = []
  end

  base_stats = [["baseHP", "hp"], ["baseAttack", "at"],["baseDefense", "df"],["baseSpeed", "sp"],["baseSpAttack", "sa"],["baseSpDefense", "sd"]] 
  base_stats.each do |stat|
    if line.include?(stat[0])
      val = line[/\d+/].to_i
      em_mons[current_pok]["bs"][stat[1]] = val 
    end
  end

  if line.include?("EVO_")
    begin
      evo_data = parse_evolution(line)
      em_mons[current_pok]["evos"] << evo_data
      evo_items[evo_data[:parameter]] = 0 if evo_data[:method] == "ITEM"
    rescue
      binding.pry
    end
  end

  if line.include?(".abilities")
    

    begin
      abilities = line[/\{(.*?)\}/, 1].split(",").map(&:strip).map {|ab| format_name(ab, "ABILITY_")}
    rescue
      # Handle custom ability definitions
      line = sub_vars(var_definitions, line)
      abilities = line[/\{(.*?)\}/, 1].split(",").map(&:strip).map {|ab| format_name(ab, "ABILITY_")}
    end
    em_mons[current_pok]["abilities"] = abilities if !em_mons[current_pok]["abilities"]
  end

  if line.include?("#define") and line.include?("TYPE_")
    if line.include?(":")
      types = ["Fairy"]
    else
      var_name = line.split("#define")[1].split("{")[0].strip
      types = line[/\{(.*?)\}/, 1].split(",").map(&:strip).map {|ab| format_name(ab, "TYPE_")}.uniq
      type_defs[var_name] = types if !type_defs[var_name]
    end  
  end

  if line.include?(".types")
    type_value = line.split("=")[1].split(",")[0].strip
    
    line.gsub(/[A-Z]*_FAMILY_TYPE/, "TYPE_FAIRY")
    if type_defs[type_value]
      em_mons[current_pok]["types"] = type_defs[type_value]
    else
      types = line[/[\(\{}](.*?)[\)\}]/, 1].split(",").map(&:strip).map {|ab| format_name(ab, "TYPE_")}.uniq
      em_mons[current_pok]["types"] = types
    end
  end
  
  if line.include?(".growthRate")
    gr = growths[line.split(".growthRate = ")[1].split(",")[0]]

    if em_mons[current_pok]
      em_mons[current_pok]["gr"] = gr
    else
      em_mons[current_pok] = {}
      em_mons[current_pok]["gr"] = gr
    end

    if em_mons[possible_base_form]
      em_mons[possible_base_form]["gr"] = gr
    end
  end

  if line.include?(".genderRatio")
    value = line.split(".genderRatio = ")[1]&.split(",")&.first
    gender_ratio = parse_gender_ratio(value)
    em_mons[current_pok]["genderRatio"] = gender_ratio unless gender_ratio.nil?
  end
end


em_mons["unown"]["gr"] = 0
em_mons["basculin"]["gr"] = 0
em_mons["vivillon"]["gr"] = 0
em_mons["florges"]["gr"] = 0
em_mons["furfrou"]["gr"] = 0
em_mons["minior"]["gr"] = 3
em_mons["alcremie"]["gr"] = 0
em_mons["dudunsparce"]["gr"] = 0


# exception for aegislash and basculegion


em_mons["aegislashshield"] = em_mons["aegislash"]
# em_mons["aegislashshield"]["learnset_info"] = {}
# em_mons["aegislashshield"]["learnset_info"]["learnset"] = em_mons["aegislash"]["learnset_info"]["learnset"]
# em_mons["aegislashshield"]["learnset_info"]["tms"] = em_mons["aegislash"]["learnset_info"]["tms"]
# em_mons["aegislashshield"]["gr"] = em_mons["aegislash"]["gr"]

em_mons["basculegionf"]  = em_mons["basculegion"]
# em_mons["basculegionf"]["learnset_info"]["learnset"] = em_mons["basculegion"]["learnset_info"]["learnset"]
# em_mons["basculegionf"]["learnset_info"]["tms"] = em_mons["basculegion"]["learnset_info"]["tms"]
# em_mons["basculegionf"]["gr"] = em_mons["basculegion"]["gr"]




custom_megas = []
custom_primals = []
unhandled = []



em_mons = em_mons.transform_keys do |species_name|
  resolved_species_name = resolve_species_name(mons_by_id, species_name)
  output_species_name = nil

  if resolved_species_name
    output_species_name = resolved_species_name
  else
    if showdown_ignore_list.index species_name
      output_species_name = species_name
    else
      # p species_name
      # male forms
      if species_name[-1] == "m" && mons_by_id[species_name[0..-2]]
        # p species_name[0..-2].capitalize
        output_species_name = species_name[0..-2].capitalize
      # custom mega forms
      elsif species_name[-4..-1] == "mega" && mons_by_id[species_name[0..-5]]
        # p species_name[0..-5].capitalize + "-Mega"
        output_species_name = species_name[0..-5].capitalize + "-Mega"
        custom_megas << output_species_name
      # custom mega forms with another letter after -mega
      elsif species_name[-5..-2] == "mega" && mons_by_id[species_name[0..-6]]
        # p species_name[0..-5].capitalize + "-Mega"
        output_species_name = species_name[0..-6].capitalize + "-Mega-" + species_name[-1].capitalize
        custom_megas << output_species_name
      elsif species_name.include?("primal")
        output_species_name = species_name.capitalize.gsub("primal", "-Primal")
        custom_primals << output_species_name
      else    
        unhandled << species_name
        output_species_name = species_name.capitalize
      end   
    end
  end

  substitute_species_name(output_species_name)
end

showdown_ignore_list.each do |species_name|
  em_mons.delete species_name
end

p "The following have been detected as custom megas #{custom_megas}"
p "The following have been detected as custom primals #{custom_primals}"
p "The following have been detected as custom mons #{unhandled}"

backfill_missing_base_data!(em_mons, mons_by_id)

em_mons.each do |species_name, species_data|
  next unless species_data.is_a?(Hash)
  next unless species_data['genderRatio'].nil?

  showdown_entry = mons_by_id[normalize_id(species_name)]
  fallback_ratio = fallback_gender_ratio_from_showdown_entry(showdown_entry)
  species_data['genderRatio'] = fallback_ratio unless fallback_ratio.nil?
end

File.write("./output/mons.json", JSON.pretty_generate(em_mons))

abils = {}
em_mons.each do |k,v|
  abils[k] = v["abilities"]
end

File.write("./output/abils.json", JSON.pretty_generate(abils))
File.write("./output/evo_items.json", JSON.pretty_generate(evo_items))
