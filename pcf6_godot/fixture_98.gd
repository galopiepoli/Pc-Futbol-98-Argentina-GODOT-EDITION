extends RefCounted

# Apertura 1998 (round, home and away only). Source: Argentina 1998/99,
# Javier Roimiser and Pablo Ciullini, RSSSF, https://www.rsssf.org/tablesa/arg99.html
const AJ := 1607
const BE := 1633
const BO := 1816
const CO := 1521
const ES := 1742
const FE := 1580
const GJ := 1804
const GL := 1850
const HU := 1594
const IN := 1731
const LA := 1530
const NE := 1849
const PL := 1548
const RA := 1818
const RI := 2025
const RO := 2142
const SL := 1825
const TA := 1759
const UN := 1699
const VE := 1506

const FECHAS := [
	[[SL, PL], [TA, RA], [RI, VE], [ES, CO], [RO, NE], [LA, HU], [UN, GL], [FE, BO], [AJ, GJ], [IN, BE]],
	[[VE, ES], [NE, IN], [AJ, RI], [CO, SL], [PL, TA], [RA, RO], [BE, LA], [BO, GJ], [HU, UN], [GL, FE]],
	[[FE, HU], [ES, RI], [BO, AJ], [SL, VE], [TA, CO], [RO, PL], [IN, RA], [UN, BE], [GJ, GL], [LA, NE]],
	[[VE, TA], [NE, UN], [RI, SL], [GL, BO], [CO, RO], [PL, IN], [RA, LA], [BE, FE], [HU, GJ], [AJ, ES]],
	[[UN, RA], [IN, CO], [TA, RI], [SL, ES], [BO, HU], [GL, AJ], [RO, VE], [LA, PL], [GJ, BE], [FE, NE]],
	[[AJ, SL], [RA, FE], [RI, RO], [ES, TA], [BE, BO], [HU, GL], [VE, IN], [CO, LA], [NE, GJ], [PL, UN]],
	[[HU, AJ], [GJ, RA], [IN, RI], [RO, ES], [TA, SL], [BO, NE], [GL, BE], [UN, CO], [LA, VE], [FE, PL]],
	[[RI, LA], [ES, IN], [SL, RO], [AJ, TA], [RA, BO], [BE, HU], [VE, UN], [CO, FE], [PL, GJ], [NE, GL]],
	[[GL, RA], [UN, RI], [RO, TA], [IN, SL], [BO, PL], [HU, NE], [BE, AJ], [FE, VE], [GJ, CO], [LA, ES]],
	[[VE, GJ], [TA, IN], [CO, BO], [RI, FE], [ES, UN], [SL, LA], [PL, GL], [RA, HU], [NE, BE], [AJ, RO]],
	[[HU, PL], [BE, RA], [GJ, RI], [UN, SL], [LA, TA], [IN, RO], [BO, VE], [GL, CO], [NE, AJ], [FE, ES]],
	[[SL, FE], [TA, UN], [VE, GL], [CO, HU], [RI, BO], [ES, GJ], [RO, LA], [AJ, IN], [RA, NE], [PL, BE]],
	[[LA, IN], [GL, RI], [BO, ES], [GJ, SL], [FE, TA], [RA, AJ], [HU, VE], [BE, CO], [NE, PL], [UN, RO]],
	[[IN, UN], [VE, BE], [RI, HU], [ES, GL], [SL, BO], [RO, FE], [AJ, LA], [PL, RA], [CO, NE], [TA, GJ]],
	[[RA, CO], [BE, RI], [HU, ES], [GL, SL], [BO, TA], [GJ, RO], [FE, IN], [PL, AJ], [NE, VE], [UN, LA]],
	[[VE, RA], [RO, BO], [RI, NE], [SL, HU], [TA, GL], [IN, GJ], [LA, FE], [AJ, UN], [CO, PL], [ES, BE]],
	[[PL, VE], [BE, SL], [RA, RI], [NE, ES], [HU, TA], [GL, RO], [BO, IN], [GJ, LA], [FE, UN], [CO, AJ]],
	[[RI, PL], [IN, GL], [TA, BE], [RO, HU], [UN, GJ], [ES, RA], [SL, NE], [LA, BO], [VE, CO], [AJ, FE]],
	[[BE, RO], [HU, IN], [CO, RI], [NE, TA], [PL, ES], [RA, SL], [BO, UN], [GJ, FE], [VE, AJ], [GL, LA]],
]
