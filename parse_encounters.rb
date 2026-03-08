require 'json'
require_relative 'helpers'
require 'pry'

encs = JSON.parse(File.read("../src/data/wild_encounters.json"))["wild_encounter_groups"].first
mons_by_id = JSON.parse(File.read("showdown_defaults/mons_by_id.json"))

locations = encs["encounters"]

fields = encs["fields"]

pool_types = ["land_mons", "water_mons", "rock_smash_mons", "fishing_mons"]
calc_encs = [] 


rates = {
	"land_mons" => [20,20,10,10,10,10,5,5,4,4,1,1],
	"water_mons" => [60,30,5,4,1],
	"rock_smash_mons" => [60,30,5,4,1],
	"fishing_mons" => [34,33,33,34,33,33,40,40,15,4,1]
}


locations.each do |loc|
	loc_data = {}

	loc_data["name"] = loc["base_label"][1..-1]

	loc_data["pools"] = []

	# For each encounter pool type
	pool_types.each do |ptype|

		
		pool = {
			"poolType" => ptype,
			"mons" => {},
			"max_level" => 0
		}
		
		# If pool exists
		if loc[ptype]
			pool_mons = loc[ptype]["mons"]
			
			# For each mon in the  pool
			pool_mons.each_with_index do |mon, i|
				
				species_name = species_sub(mon["species"].split("SPECIES_")[1]).downcase.gsub("_", "")

				pool["max_level"] = mon["max_level"] if mon["max_level"] > pool["max_level"]
				
				# handle male forms
				if !mons_by_id[species_name] && mons_by_id[species_name[0..-2]]
					species_name = species_name[0..-2]
				end
				
				# Split up fishing encounters
				if ptype == "fishing_mons"
					pool["poolType"] = "superRod"
					pool["poolType"] = "goodRod" if i <= 5  
					pool["poolType"] = "oldRod" if i <= 2	
				end


				pool["mons"][mons_by_id[species_name]["name"]] ||= 0
				pool["mons"][mons_by_id[species_name]["name"]] += rates[ptype][i]

	
				if ptype == "fishing_mons" and (i == 2 || i == 5) 
					loc_data["pools"] << pool.clone
					pool["mons"] = {}
				end
			end

			loc_data["pools"] << pool
		end
		
	end
	calc_encs << loc_data

end


File.write("output/encs.json", JSON.pretty_generate(calc_encs))




# Pools have poolType, maxLvl, mons