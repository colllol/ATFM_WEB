-- 2026-11-01: Reclassify ALL / MOVED / NOT MOVED for DaylyFlight search.
-- ALL (P_STT other than 0/1): no movement-state filter.
-- MOVED (P_STT=1): completed by ATD/ATA route rules, or cancelled by CNL.
-- NOT MOVED (P_STT=0): exact complement of MOVED.
-- MOVEFINISH is intentionally no longer used by this search filter.
-- This is a packaged procedure block. Replace GetDaylyFlight_GetAll in the
-- FLIGHT_DAYFLIGHT package body, then compile the package body.
-- Complete procedure block for FLIGHT_DAYFLIGHT package body.
-- Replace the existing GetDaylyFlight_GetAll procedure block with this block.
-- This is a packaged procedure, not a standalone CREATE PROCEDURE statement;
-- redeploy the full FLIGHT_DAYFLIGHT package body after replacement.
-- FROM_AIRP and TO_AIRP use case-insensitive substring matching.

PROCEDURE GetDaylyFlight_GetAll(p_FLIGHTNBR in T_DAY_FLIGHTS.FLIGHTNBR%type default null 
                        ,p_STATUS in T_DAY_FLIGHTS.STATUS%type default null 
                        ,p_STT number 
                        ,p_FLIGHT_PK number 
                        ,p_PERMTYPE in T_DAY_FLIGHTS.PERMTYPE%type default null 
                        ,p_PURPOSE in T_DAY_FLIGHTS.PURPOSE%type default null 
                        ,p_TO_AIRP in T_DAY_FLIGHTS.TO_AIRP%type default null 
                        ,p_LASTUSER in T_DAY_FLIGHTS.LASTUSER%type default null 
                        ,p_PLAN_STATUS in T_DAY_FLIGHTS.PLAN_STATUS%type default null 
                        ,p_DOF date
                        ,p_REGISTRATION in T_DAY_FLIGHTS.REGISTRATION%type default null 
                        ,p_REMARK in T_DAY_FLIGHTS.REMARK%type default null 
                        ,p_NBR in T_DAY_FLIGHTS.NBR%type default null 
                        ,p_CRAFT_ID number
                        ,p_VALIDHOURS number
                        ,p_DATE_OLD date
                        ,p_LETTERNBR_PK date
                        ,p_CRAFT_TYPE in T_DAY_FLIGHTS.CRAFT_TYPE%type default null 
                        ,p_MTOW number
                        ,p_FLIGHT_TYPE in T_DAY_FLIGHTS.FLIGHT_TYPE%type default null 
                        ,p_ATA in T_DAY_FLIGHTS.ATA%type default null 
                        ,p_VIA in T_DAY_FLIGHTS.VIA%type default null 
                        ,p_OPER_ID in T_DAY_FLIGHTS.OPER_ID%type default null 
                        ,p_ATD in T_DAY_FLIGHTS.ATD%type default null 
                        ,p_CODE in T_DAY_FLIGHTS.CODE%type default null 
                        ,p_ETA in T_DAY_FLIGHTS.ETA%type default null 
                        ,p_ETD in T_DAY_FLIGHTS.ETD%type default null 
                        ,p_FLIGHT_ID number 
                        ,p_PERMNBR in T_DAY_FLIGHTS.PERMNBR%type default null 
                        ,p_FROM_AIRP in T_DAY_FLIGHTS.FROM_AIRP%type default null 
                        ,p_FLIGHTDATE in T_DAY_FLIGHTS.FLIGHTDATE%type default null                        
                        ,p_KHUNGGIO1 varchar2
                        ,p_KHUNGGIO2 varchar2
                        ,p_RowStart number
                        ,p_RowFinish number
                        ,p_LETTER_TYPE varchar2
                        ,p_ROUTE varchar2
                        ,p_ROUTE_TT varchar2 
                        ,P_OUT_CURSOR out T_CURSOR
                        ,p_PTD in T_DAY_FLIGHTS.EOBT%type default null) is
                TuGio date;
                DenGio date;
                axR number;
                rnumber number;
                 P_Date varchar(200);
        begin
            P_Date:=TO_CHAR(p_FLIGHTDATE, 'DD-Mon-YYYY');
            
           --insert into t_log values ('GetDaylyFlight_GetAll',TO_CHAR(p_FLIGHTDATE, 'DD-Mon-YYYY'),P_Date);
           -- commit;
            
            --Day la QN
            IF (p_FLIGHT_TYPE='QN') Then

                IF (p_STT='0') then                  
                    select Count(*) into rnumber
                    
                    --(select T_DAY_FLIGHTS.VIA from T_DAY_FLIGHTS where T_DAY_FLIGHTS.FLIGHT_ID = a.FLIGHT_ID) VIAGOC,
                    --m.LETTER_TYPE 
                    from T_DAY_FLIGHTS_GOINGON a
                        --left join T_REALPLAN_LETTER m on  m.flight_id_cus = a.id and m.isselect =1
                        where (p_FLIGHTNBR is null or p_FLIGHTNBR='' or UPPER(a.FLIGHTNBR) like '%'||UPPER(p_FLIGHTNBR)||'%' )
                       -- and (p_STATUS is null or p_STATUS='' or p_STATUS='0' or UPPER(STATUS) like UPPER('%'||p_STATUS||'%') )
                        and (
                            p_STT = CASE
                                WHEN a.FLIGHT_ID IS NOT NULL
                                 AND (
                                        NVL(UPPER(TRIM(a.LETTER_TYPE)), '#') = 'CNL'
                                     OR UPPER(NVL(a.REMARK, '#')) LIKE '%CNL%'
                                     OR (
                                            NVL(UPPER(TRIM(a.FROM_AIRP)), '#') LIKE 'VV%'
                                        AND NVL(UPPER(TRIM(a.TO_AIRP)), '#') LIKE 'VV%'
                                        AND TRIM(a.ATD) IS NOT NULL
                                        AND TRIM(a.ATA) IS NOT NULL
                                     )
                                     OR (
                                            NVL(UPPER(TRIM(a.PERMTYPE)), '#') = 'LD'
                                        AND NVL(UPPER(TRIM(a.FROM_AIRP)), '#') LIKE 'VV%'
                                        AND TRIM(a.TO_AIRP) IS NOT NULL
                                        AND UPPER(TRIM(a.TO_AIRP)) NOT LIKE 'VV%'
                                        AND TRIM(a.ATD) IS NOT NULL
                                     )
                                     OR (
                                            NVL(UPPER(TRIM(a.PERMTYPE)), '#') = 'LD'
                                        AND TRIM(a.FROM_AIRP) IS NOT NULL
                                        AND UPPER(TRIM(a.FROM_AIRP)) NOT LIKE 'VV%'
                                        AND NVL(UPPER(TRIM(a.TO_AIRP)), '#') LIKE 'VV%'
                                        AND TRIM(a.ATA) IS NOT NULL
                                     )
                                 )
                                THEN 1
                                ELSE 0
                            END
                        )
                        and (p_PERMTYPE is null or p_PERMTYPE='' or UPPER(a.PERMTYPE) = UPPER(p_PERMTYPE))
                        and (p_PURPOSE is null or p_PURPOSE='' or UPPER(a.PURPOSE) like UPPER('%'||p_PURPOSE||'%' ))
                        and (p_TO_AIRP is null or p_TO_AIRP='' or UPPER(TRIM(a.TO_AIRP)) LIKE '%' || UPPER(TRIM(p_TO_AIRP)) || '%')
                        and (p_PLAN_STATUS is null or p_PLAN_STATUS='' or a.PLAN_STATUS like '%'||p_PLAN_STATUS||'%' )
                        and (p_DOF is null or p_DOF='' or to_date(a.dof) = to_date(p_DOF) )
                        and (p_REGISTRATION is null or p_REGISTRATION='' or UPPER(a.REGISTRATION) like UPPER('%'||p_REGISTRATION||'%') )
                        and (p_REMARK is null or p_REMARK='' or UPPER(a.REMARK) like UPPER('%'||p_REMARK||'%') )
                        and (p_NBR is null or p_NBR='' or UPPER(a.NBR) like UPPER('%'||p_NBR||'%' ))
                        and (p_CRAFT_ID is null or p_CRAFT_ID='' or p_CRAFT_ID=0 or a.CRAFT_ID = p_CRAFT_ID)
                        and (p_VALIDHOURS is null or p_VALIDHOURS='' or p_VALIDHOURS=0 or a.VALIDHOURS = p_VALIDHOURS)
                        and (p_CRAFT_TYPE is null or p_CRAFT_TYPE='' or UPPER(a.CRAFT_TYPE) like UPPER('%'||p_CRAFT_TYPE||'%' ))
                        --and (p_DATE_OLD is null or p_DATE_OLD='' or to_date(DATE_OLD) = to_date(p_DATE_OLD) )

                        and (p_VIA is null or p_VIA='' or UPPER(a.VIA) like UPPER('%'||p_VIA||'%' ))
                        and (p_OPER_ID is null or p_OPER_ID='' or a.OPER_ID like '%'||p_OPER_ID||'%' )
                        and (p_CODE is null or p_CODE='' or a.CODE like '%'||p_CODE||'%' )
                        and (p_PERMNBR is null or p_PERMNBR='' or UPPER(a.PERMNBR) like '%'|| UPPER(p_PERMNBR)||'%' )
                        and (p_FROM_AIRP is null or p_FROM_AIRP='' or UPPER(TRIM(a.FROM_AIRP)) LIKE '%' || UPPER(TRIM(p_FROM_AIRP)) || '%')
                        and (p_To_AIRP is null or p_To_AIRP='' or UPPER(TRIM(a.TO_AIRP)) LIKE '%' || UPPER(TRIM(p_TO_AIRP)) || '%')
                        --and (FLIGHTDATE = to_date('18-04-2018','dd-mm-yyyy' ))
                        and (p_FLIGHTDATE is null or p_FLIGHTDATE='' or a.FLIGHTDATE = p_FLIGHTDATE )
                        and (p_ETA is null or p_ETA='' or compareHour(a.ETA) between compareHour(p_KHUNGGIO1) and compareHour(p_KHUNGGIO2))
                        and (p_ETA is null or p_ETA='' or UPPER(TRIM(p_ETA)) = 'ETA' or UPPER(a.ETA) LIKE '%' || UPPER(TRIM(p_ETA)) || '%')
                        and (p_ETD is null or p_ETD ='' or compareHour(a.ETD) between compareHour(p_KHUNGGIO1) and compareHour(p_KHUNGGIO2))
                        and (p_ETD is null or p_ETD ='' or UPPER(TRIM(p_ETD)) = 'ETD' or UPPER(a.ETD) LIKE '%' || UPPER(TRIM(p_ETD)) || '%')
                        and (p_PTD is null or p_PTD='' or UPPER(a.EOBT) LIKE '%' || UPPER(TRIM(p_PTD)) || '%')
                        and (p_ATD is null or p_ATD='' or compareHour(a.ATD) between compareHour(p_KHUNGGIO1) and compareHour(p_KHUNGGIO2))
                        and (p_ATD is null or p_ATD='' or UPPER(TRIM(p_ATD)) = 'ATD' or UPPER(a.ATD) LIKE '%' || UPPER(TRIM(p_ATD)) || '%')
                        and (p_ATA is null or p_ATA='' or compareHour(a.ATA) between compareHour(p_KHUNGGIO1) and compareHour(p_KHUNGGIO2))
                        and (p_ATA is null or p_ATA='' or UPPER(TRIM(p_ATA)) = 'ATA' or UPPER(a.ATA) LIKE '%' || UPPER(TRIM(p_ATA)) || '%')
                        and (p_LETTER_TYPE is null or p_LETTER_TYPE=''  or a.LETTER_TYPE = p_LETTER_TYPE)
                        and (p_ROUTE is null or p_ROUTE=''  or  regexp_like (UPPER(ROUTE),UPPER(p_ROUTE)))
                        and (p_ROUTE_TT is null or p_ROUTE_TT=''  or  regexp_like (UPPER(ROUTE_TT),UPPER(p_ROUTE_TT)))
                        --and (a.FROM_AIRP like 'VV%' AND a.TO_AIRP like 'VV%')                        
                       
                        and (UPPER(a.OPER_ID) IN ('BAV','HVN','VJC','PIC','VFC','HAI','SPQ', 'VAG','VNC', 'VNB', 'VNA'))
                       --AND ((OPER_ID IS NULL) OR (REGISTRATION IS NULL) OR (CRAFT_TYPE IS NULL)) 
 --AND ((FROM_AIRP like 'VV%' AND ATD IS NOT NULL)  OR (TO_AIRP like 'VV%' AND ATA IS NOT NULL)) AND (LETTER_TYPE <>'CNL')
                        --and (ROUTE IS NOT NULL)
                        --and (ROUTE_TT IS NOT NULL)
                        --and isaccess=1
                        --and T_DAY_FLIGHTS.STATUS IN (3)
                        --and  hasperm=1
                            --order by a.DateUpdate desc;
                            order by a.DateUpdate DESC;
                            
                            --for update skip locked;
            
            
            
            open P_OUT_CURSOR for 
            select * from (
            select d.*
            ,c.MA as CRAFT_T
            ,(select T_DAY_FLIGHTS.VIA from T_DAY_FLIGHTS where T_DAY_FLIGHTS.FLIGHT_ID = d.FLIGHT_ID) VIAGOC
            --,t.via VIAGOC
                from (
                    select g.*,rnumber as SumRecord, rownum as rnum from(
                    select  a.*--,
                    
                    --(select T_DAY_FLIGHTS.VIA from T_DAY_FLIGHTS where T_DAY_FLIGHTS.FLIGHT_ID = a.FLIGHT_ID) VIAGOC,
                    --m.LETTER_TYPE 
                    from T_DAY_FLIGHTS_GOINGON a
                        --left join T_REALPLAN_LETTER m on  m.flight_id_cus = a.id and m.isselect =1
                        where (p_FLIGHTNBR is null or p_FLIGHTNBR='' or UPPER(a.FLIGHTNBR) like '%'||UPPER(p_FLIGHTNBR)||'%' )
                       -- and (p_STATUS is null or p_STATUS='' or p_STATUS='0' or UPPER(STATUS) like UPPER('%'||p_STATUS||'%') )
                        and (
                            p_STT = CASE
                                WHEN a.FLIGHT_ID IS NOT NULL
                                 AND (
                                        NVL(UPPER(TRIM(a.LETTER_TYPE)), '#') = 'CNL'
                                     OR UPPER(NVL(a.REMARK, '#')) LIKE '%CNL%'
                                     OR (
                                            NVL(UPPER(TRIM(a.FROM_AIRP)), '#') LIKE 'VV%'
                                        AND NVL(UPPER(TRIM(a.TO_AIRP)), '#') LIKE 'VV%'
                                        AND TRIM(a.ATD) IS NOT NULL
                                        AND TRIM(a.ATA) IS NOT NULL
                                     )
                                     OR (
                                            NVL(UPPER(TRIM(a.PERMTYPE)), '#') = 'LD'
                                        AND NVL(UPPER(TRIM(a.FROM_AIRP)), '#') LIKE 'VV%'
                                        AND TRIM(a.TO_AIRP) IS NOT NULL
                                        AND UPPER(TRIM(a.TO_AIRP)) NOT LIKE 'VV%'
                                        AND TRIM(a.ATD) IS NOT NULL
                                     )
                                     OR (
                                            NVL(UPPER(TRIM(a.PERMTYPE)), '#') = 'LD'
                                        AND TRIM(a.FROM_AIRP) IS NOT NULL
                                        AND UPPER(TRIM(a.FROM_AIRP)) NOT LIKE 'VV%'
                                        AND NVL(UPPER(TRIM(a.TO_AIRP)), '#') LIKE 'VV%'
                                        AND TRIM(a.ATA) IS NOT NULL
                                     )
                                 )
                                THEN 1
                                ELSE 0
                            END
                        )
                        and (p_PERMTYPE is null or p_PERMTYPE='' or UPPER(a.PERMTYPE) = UPPER(p_PERMTYPE))
                        and (p_PURPOSE is null or p_PURPOSE='' or UPPER(a.PURPOSE) like UPPER('%'||p_PURPOSE||'%' ))
                        and (p_TO_AIRP is null or p_TO_AIRP='' or UPPER(TRIM(a.TO_AIRP)) LIKE '%' || UPPER(TRIM(p_TO_AIRP)) || '%')
                        and (p_PLAN_STATUS is null or p_PLAN_STATUS='' or a.PLAN_STATUS like '%'||p_PLAN_STATUS||'%' )
                        and (p_DOF is null or p_DOF='' or to_date(a.dof) = to_date(p_DOF) )
                        and (p_REGISTRATION is null or p_REGISTRATION='' or UPPER(a.REGISTRATION) like UPPER('%'||p_REGISTRATION||'%') )
                        and (p_REMARK is null or p_REMARK='' or UPPER(a.REMARK) like UPPER('%'||p_REMARK||'%') )
                        and (p_NBR is null or p_NBR='' or UPPER(a.NBR) like UPPER('%'||p_NBR||'%' ))
                        and (p_CRAFT_ID is null or p_CRAFT_ID='' or p_CRAFT_ID=0 or a.CRAFT_ID = p_CRAFT_ID)
                        and (p_VALIDHOURS is null or p_VALIDHOURS='' or p_VALIDHOURS=0 or a.VALIDHOURS = p_VALIDHOURS)
                        and (p_CRAFT_TYPE is null or p_CRAFT_TYPE='' or UPPER(a.CRAFT_TYPE) like UPPER('%'||p_CRAFT_TYPE||'%' ))
                        --and (p_DATE_OLD is null or p_DATE_OLD='' or to_date(DATE_OLD) = to_date(p_DATE_OLD) )

                        and (p_VIA is null or p_VIA='' or UPPER(a.VIA) like UPPER('%'||p_VIA||'%' ))
                        and (p_OPER_ID is null or p_OPER_ID='' or a.OPER_ID like '%'||p_OPER_ID||'%' )
                        and (p_CODE is null or p_CODE='' or a.CODE like '%'||p_CODE||'%' )
                        and (p_PERMNBR is null or p_PERMNBR='' or UPPER(a.PERMNBR) like '%'|| UPPER(p_PERMNBR)||'%' )
                        and (p_FROM_AIRP is null or p_FROM_AIRP='' or UPPER(TRIM(a.FROM_AIRP)) LIKE '%' || UPPER(TRIM(p_FROM_AIRP)) || '%')
                        and (p_To_AIRP is null or p_To_AIRP='' or UPPER(TRIM(a.TO_AIRP)) LIKE '%' || UPPER(TRIM(p_TO_AIRP)) || '%')
                        --and (FLIGHTDATE = to_date('18-04-2018','dd-mm-yyyy' ))
                        and (p_FLIGHTDATE is null or p_FLIGHTDATE='' or a.FLIGHTDATE = p_FLIGHTDATE )
                        and (p_ETA is null or p_ETA='' or compareHour(a.ETA) between compareHour(p_KHUNGGIO1) and compareHour(p_KHUNGGIO2))
                        and (p_ETA is null or p_ETA='' or UPPER(TRIM(p_ETA)) = 'ETA' or UPPER(a.ETA) LIKE '%' || UPPER(TRIM(p_ETA)) || '%')
                        and (p_ETD is null or p_ETD ='' or compareHour(a.ETD) between compareHour(p_KHUNGGIO1) and compareHour(p_KHUNGGIO2))
                        and (p_ETD is null or p_ETD ='' or UPPER(TRIM(p_ETD)) = 'ETD' or UPPER(a.ETD) LIKE '%' || UPPER(TRIM(p_ETD)) || '%')
                        and (p_PTD is null or p_PTD='' or UPPER(a.EOBT) LIKE '%' || UPPER(TRIM(p_PTD)) || '%')
                        and (p_ATD is null or p_ATD='' or compareHour(a.ATD) between compareHour(p_KHUNGGIO1) and compareHour(p_KHUNGGIO2))
                        and (p_ATD is null or p_ATD='' or UPPER(TRIM(p_ATD)) = 'ATD' or UPPER(a.ATD) LIKE '%' || UPPER(TRIM(p_ATD)) || '%')
                        and (p_ATA is null or p_ATA='' or compareHour(a.ATA) between compareHour(p_KHUNGGIO1) and compareHour(p_KHUNGGIO2))
                        and (p_ATA is null or p_ATA='' or UPPER(TRIM(p_ATA)) = 'ATA' or UPPER(a.ATA) LIKE '%' || UPPER(TRIM(p_ATA)) || '%')
                        and (p_LETTER_TYPE is null or p_LETTER_TYPE=''  or a.LETTER_TYPE = p_LETTER_TYPE)
                        and (p_ROUTE is null or p_ROUTE=''  or  regexp_like (UPPER(ROUTE),UPPER(p_ROUTE)))
                        and (p_ROUTE_TT is null or p_ROUTE_TT=''  or  regexp_like (UPPER(ROUTE_TT),UPPER(p_ROUTE_TT)))
                         --and (a.FROM_AIRP like 'VV%' AND a.TO_AIRP like 'VV%')                        
                       --AND ((OPER_ID IS NULL) OR (REGISTRATION IS NULL) OR (CRAFT_TYPE IS NULL)) 
 --AND ((FROM_AIRP like 'VV%' AND ATD IS NOT NULL)  OR (TO_AIRP like 'VV%' AND ATA IS NOT NULL)) AND (LETTER_TYPE <>'CNL')
                        and (UPPER(a.OPER_ID) IN ('BAV','HVN','VJC','PIC','VFC','HAI','SPQ', 'VAG','VNC', 'VNB', 'VNA'))
                        --and (ROUTE IS NOT NULL)
                        --and (ROUTE_TT IS NOT NULL)
                        --and isaccess=1
                        --and T_DAY_FLIGHTS.STATUS IN (3)
                        --and  hasperm=1
                            order by a.DateUpdate DESC                       
                    )g )d
                left join M_CRAFT_TYPE c on d.Craft_ID = c.CRAFT_ID  
                --left join T_DAY_FLIGHTS t on d.FLIGHT_ID = t.FLIGHT_ID 
            )
                where rnum between p_RowStart and p_RowFinish
                    order by DateUpdate DESC;

                ELSIF (p_STT='1') then

                    select Count(*) into rnumber
                    
                    --(select T_DAY_FLIGHTS.VIA from T_DAY_FLIGHTS where T_DAY_FLIGHTS.FLIGHT_ID = a.FLIGHT_ID) VIAGOC,
                    --m.LETTER_TYPE 
                    from T_DAY_FLIGHTS_GOINGON a
                        --left join T_REALPLAN_LETTER m on  m.flight_id_cus = a.id and m.isselect =1
                        where (p_FLIGHTNBR is null or p_FLIGHTNBR='' or UPPER(a.FLIGHTNBR) like '%'||UPPER(p_FLIGHTNBR)||'%' )
                       -- and (p_STATUS is null or p_STATUS='' or p_STATUS='0' or UPPER(STATUS) like UPPER('%'||p_STATUS||'%') )
                     and (
                         p_STT = CASE
                             WHEN a.FLIGHT_ID IS NOT NULL
                              AND (
                                     NVL(UPPER(TRIM(a.LETTER_TYPE)), '#') = 'CNL'
                                  OR UPPER(NVL(a.REMARK, '#')) LIKE '%CNL%'
                                  OR (
                                         NVL(UPPER(TRIM(a.FROM_AIRP)), '#') LIKE 'VV%'
                                     AND NVL(UPPER(TRIM(a.TO_AIRP)), '#') LIKE 'VV%'
                                     AND TRIM(a.ATD) IS NOT NULL
                                     AND TRIM(a.ATA) IS NOT NULL
                                  )
                                  OR (
                                         NVL(UPPER(TRIM(a.PERMTYPE)), '#') = 'LD'
                                     AND NVL(UPPER(TRIM(a.FROM_AIRP)), '#') LIKE 'VV%'
                                     AND TRIM(a.TO_AIRP) IS NOT NULL
                                     AND UPPER(TRIM(a.TO_AIRP)) NOT LIKE 'VV%'
                                     AND TRIM(a.ATD) IS NOT NULL
                                  )
                                  OR (
                                         NVL(UPPER(TRIM(a.PERMTYPE)), '#') = 'LD'
                                     AND TRIM(a.FROM_AIRP) IS NOT NULL
                                     AND UPPER(TRIM(a.FROM_AIRP)) NOT LIKE 'VV%'
                                     AND NVL(UPPER(TRIM(a.TO_AIRP)), '#') LIKE 'VV%'
                                     AND TRIM(a.ATA) IS NOT NULL
                                  )
                              )
                             THEN 1
                             ELSE 0
                         END
                     )
                        and (p_PERMTYPE is null or p_PERMTYPE='' or UPPER(a.PERMTYPE) = UPPER(p_PERMTYPE))
                        and (p_PURPOSE is null or p_PURPOSE='' or UPPER(a.PURPOSE) like UPPER('%'||p_PURPOSE||'%' ))
                        and (p_TO_AIRP is null or p_TO_AIRP='' or UPPER(TRIM(a.TO_AIRP)) LIKE '%' || UPPER(TRIM(p_TO_AIRP)) || '%')
                        and (p_PLAN_STATUS is null or p_PLAN_STATUS='' or a.PLAN_STATUS like '%'||p_PLAN_STATUS||'%' )
                        and (p_DOF is null or p_DOF='' or to_date(a.dof) = to_date(p_DOF) )
                        and (p_REGISTRATION is null or p_REGISTRATION='' or UPPER(a.REGISTRATION) like UPPER('%'||p_REGISTRATION||'%') )
                        and (p_REMARK is null or p_REMARK='' or UPPER(a.REMARK) like UPPER('%'||p_REMARK||'%') )
                        and (p_NBR is null or p_NBR='' or UPPER(a.NBR) like UPPER('%'||p_NBR||'%' ))
                        and (p_CRAFT_ID is null or p_CRAFT_ID='' or p_CRAFT_ID=0 or a.CRAFT_ID = p_CRAFT_ID)
                        and (p_VALIDHOURS is null or p_VALIDHOURS='' or p_VALIDHOURS=0 or a.VALIDHOURS = p_VALIDHOURS)
                        and (p_CRAFT_TYPE is null or p_CRAFT_TYPE='' or UPPER(a.CRAFT_TYPE) like UPPER('%'||p_CRAFT_TYPE||'%' ))
                        --and (p_DATE_OLD is null or p_DATE_OLD='' or to_date(DATE_OLD) = to_date(p_DATE_OLD) )

                        and (p_VIA is null or p_VIA='' or UPPER(a.VIA) like UPPER('%'||p_VIA||'%' ))
                        and (p_OPER_ID is null or p_OPER_ID='' or a.OPER_ID like '%'||p_OPER_ID||'%' )
                        and (p_CODE is null or p_CODE='' or a.CODE like '%'||p_CODE||'%' )
                        and (p_PERMNBR is null or p_PERMNBR='' or UPPER(a.PERMNBR) like '%'|| UPPER(p_PERMNBR)||'%' )
                        and (p_FROM_AIRP is null or p_FROM_AIRP='' or UPPER(TRIM(a.FROM_AIRP)) LIKE '%' || UPPER(TRIM(p_FROM_AIRP)) || '%')
                        and (p_To_AIRP is null or p_To_AIRP='' or UPPER(TRIM(a.TO_AIRP)) LIKE '%' || UPPER(TRIM(p_TO_AIRP)) || '%')
                        --and (FLIGHTDATE = to_date('18-04-2018','dd-mm-yyyy' ))
                        and (p_FLIGHTDATE is null or p_FLIGHTDATE='' or a.FLIGHTDATE = p_FLIGHTDATE )
                        and (p_ETA is null or p_ETA='' or compareHour(a.ETA) between compareHour(p_KHUNGGIO1) and compareHour(p_KHUNGGIO2))
                        and (p_ETA is null or p_ETA='' or UPPER(TRIM(p_ETA)) = 'ETA' or UPPER(a.ETA) LIKE '%' || UPPER(TRIM(p_ETA)) || '%')
                        and (p_ETD is null or p_ETD ='' or compareHour(a.ETD) between compareHour(p_KHUNGGIO1) and compareHour(p_KHUNGGIO2))
                        and (p_ETD is null or p_ETD ='' or UPPER(TRIM(p_ETD)) = 'ETD' or UPPER(a.ETD) LIKE '%' || UPPER(TRIM(p_ETD)) || '%')
                        and (p_PTD is null or p_PTD='' or UPPER(a.EOBT) LIKE '%' || UPPER(TRIM(p_PTD)) || '%')
                        and (p_ATD is null or p_ATD='' or compareHour(a.ATD) between compareHour(p_KHUNGGIO1) and compareHour(p_KHUNGGIO2))
                        and (p_ATD is null or p_ATD='' or UPPER(TRIM(p_ATD)) = 'ATD' or UPPER(a.ATD) LIKE '%' || UPPER(TRIM(p_ATD)) || '%')
                        and (p_ATA is null or p_ATA='' or compareHour(a.ATA) between compareHour(p_KHUNGGIO1) and compareHour(p_KHUNGGIO2))
                        and (p_ATA is null or p_ATA='' or UPPER(TRIM(p_ATA)) = 'ATA' or UPPER(a.ATA) LIKE '%' || UPPER(TRIM(p_ATA)) || '%')
                        and (p_LETTER_TYPE is null or p_LETTER_TYPE=''  or a.LETTER_TYPE = p_LETTER_TYPE)
                        and (p_ROUTE is null or p_ROUTE=''  or  regexp_like (UPPER(ROUTE),UPPER(p_ROUTE)))
                        and (p_ROUTE_TT is null or p_ROUTE_TT=''  or  regexp_like (UPPER(ROUTE_TT),UPPER(p_ROUTE_TT)))
                        --and (a.FROM_AIRP like 'VV%' AND a.TO_AIRP like 'VV%')                        
                       
                        and (UPPER(a.OPER_ID) IN ('BAV','HVN','VJC','PIC','VFC','HAI','SPQ', 'VAG','VNC', 'VNB', 'VNA'))
                        --and (ROUTE IS NOT NULL)
                        --and (ROUTE_TT IS NOT NULL)
                        --and isaccess=1
                        --and T_DAY_FLIGHTS.STATUS IN (3)
                        --and  hasperm=1
                            --order by a.DateUpdate desc;
                           order by a.DateUpdate DESC ;
                            
                            --for update skip locked;
            
            
            
            open P_OUT_CURSOR for 
            select * from (
            select d.*
            ,c.MA as CRAFT_T
            ,(select T_DAY_FLIGHTS.VIA from T_DAY_FLIGHTS where T_DAY_FLIGHTS.FLIGHT_ID = d.FLIGHT_ID) VIAGOC
            --,t.via VIAGOC
                from (
                    select g.*,rnumber as SumRecord, rownum as rnum from(
                    select  a.*--,
                    
                    --(select T_DAY_FLIGHTS.VIA from T_DAY_FLIGHTS where T_DAY_FLIGHTS.FLIGHT_ID = a.FLIGHT_ID) VIAGOC,
                    --m.LETTER_TYPE 
                    from T_DAY_FLIGHTS_GOINGON a
                        --left join T_REALPLAN_LETTER m on  m.flight_id_cus = a.id and m.isselect =1
                        where (p_FLIGHTNBR is null or p_FLIGHTNBR='' or UPPER(a.FLIGHTNBR) like '%'||UPPER(p_FLIGHTNBR)||'%' )
                       -- and (p_STATUS is null or p_STATUS='' or p_STATUS='0' or UPPER(STATUS) like UPPER('%'||p_STATUS||'%') )
                     and (
                         p_STT = CASE
                             WHEN a.FLIGHT_ID IS NOT NULL
                              AND (
                                     NVL(UPPER(TRIM(a.LETTER_TYPE)), '#') = 'CNL'
                                  OR UPPER(NVL(a.REMARK, '#')) LIKE '%CNL%'
                                  OR (
                                         NVL(UPPER(TRIM(a.FROM_AIRP)), '#') LIKE 'VV%'
                                     AND NVL(UPPER(TRIM(a.TO_AIRP)), '#') LIKE 'VV%'
                                     AND TRIM(a.ATD) IS NOT NULL
                                     AND TRIM(a.ATA) IS NOT NULL
                                  )
                                  OR (
                                         NVL(UPPER(TRIM(a.PERMTYPE)), '#') = 'LD'
                                     AND NVL(UPPER(TRIM(a.FROM_AIRP)), '#') LIKE 'VV%'
                                     AND TRIM(a.TO_AIRP) IS NOT NULL
                                     AND UPPER(TRIM(a.TO_AIRP)) NOT LIKE 'VV%'
                                     AND TRIM(a.ATD) IS NOT NULL
                                  )
                                  OR (
                                         NVL(UPPER(TRIM(a.PERMTYPE)), '#') = 'LD'
                                     AND TRIM(a.FROM_AIRP) IS NOT NULL
                                     AND UPPER(TRIM(a.FROM_AIRP)) NOT LIKE 'VV%'
                                     AND NVL(UPPER(TRIM(a.TO_AIRP)), '#') LIKE 'VV%'
                                     AND TRIM(a.ATA) IS NOT NULL
                                  )
                              )
                             THEN 1
                             ELSE 0
                         END
                     )
                        and (p_PERMTYPE is null or p_PERMTYPE='' or UPPER(a.PERMTYPE) = UPPER(p_PERMTYPE))
                        and (p_PURPOSE is null or p_PURPOSE='' or UPPER(a.PURPOSE) like UPPER('%'||p_PURPOSE||'%' ))
                        and (p_TO_AIRP is null or p_TO_AIRP='' or UPPER(TRIM(a.TO_AIRP)) LIKE '%' || UPPER(TRIM(p_TO_AIRP)) || '%')
                        and (p_PLAN_STATUS is null or p_PLAN_STATUS='' or a.PLAN_STATUS like '%'||p_PLAN_STATUS||'%' )
                        and (p_DOF is null or p_DOF='' or to_date(a.dof) = to_date(p_DOF) )
                        and (p_REGISTRATION is null or p_REGISTRATION='' or UPPER(a.REGISTRATION) like UPPER('%'||p_REGISTRATION||'%') )
                        and (p_REMARK is null or p_REMARK='' or UPPER(a.REMARK) like UPPER('%'||p_REMARK||'%') )
                        and (p_NBR is null or p_NBR='' or UPPER(a.NBR) like UPPER('%'||p_NBR||'%' ))
                        and (p_CRAFT_ID is null or p_CRAFT_ID='' or p_CRAFT_ID=0 or a.CRAFT_ID = p_CRAFT_ID)
                        and (p_VALIDHOURS is null or p_VALIDHOURS='' or p_VALIDHOURS=0 or a.VALIDHOURS = p_VALIDHOURS)
                        and (p_CRAFT_TYPE is null or p_CRAFT_TYPE='' or UPPER(a.CRAFT_TYPE) like UPPER('%'||p_CRAFT_TYPE||'%' ))
                        --and (p_DATE_OLD is null or p_DATE_OLD='' or to_date(DATE_OLD) = to_date(p_DATE_OLD) )

                        and (p_VIA is null or p_VIA='' or UPPER(a.VIA) like UPPER('%'||p_VIA||'%' ))
                        and (p_OPER_ID is null or p_OPER_ID='' or a.OPER_ID like '%'||p_OPER_ID||'%' )
                        and (p_CODE is null or p_CODE='' or a.CODE like '%'||p_CODE||'%' )
                        and (p_PERMNBR is null or p_PERMNBR='' or UPPER(a.PERMNBR) like '%'|| UPPER(p_PERMNBR)||'%' )
                        and (p_FROM_AIRP is null or p_FROM_AIRP='' or UPPER(TRIM(a.FROM_AIRP)) LIKE '%' || UPPER(TRIM(p_FROM_AIRP)) || '%')
                        and (p_To_AIRP is null or p_To_AIRP='' or UPPER(TRIM(a.TO_AIRP)) LIKE '%' || UPPER(TRIM(p_TO_AIRP)) || '%')
                        --and (FLIGHTDATE = to_date('18-04-2018','dd-mm-yyyy' ))
                        and (p_FLIGHTDATE is null or p_FLIGHTDATE='' or a.FLIGHTDATE = p_FLIGHTDATE )
                        and (p_ETA is null or p_ETA='' or compareHour(a.ETA) between compareHour(p_KHUNGGIO1) and compareHour(p_KHUNGGIO2))
                        and (p_ETA is null or p_ETA='' or UPPER(TRIM(p_ETA)) = 'ETA' or UPPER(a.ETA) LIKE '%' || UPPER(TRIM(p_ETA)) || '%')
                        and (p_ETD is null or p_ETD ='' or compareHour(a.ETD) between compareHour(p_KHUNGGIO1) and compareHour(p_KHUNGGIO2))
                        and (p_ETD is null or p_ETD ='' or UPPER(TRIM(p_ETD)) = 'ETD' or UPPER(a.ETD) LIKE '%' || UPPER(TRIM(p_ETD)) || '%')
                        and (p_PTD is null or p_PTD='' or UPPER(a.EOBT) LIKE '%' || UPPER(TRIM(p_PTD)) || '%')
                        and (p_ATD is null or p_ATD='' or compareHour(a.ATD) between compareHour(p_KHUNGGIO1) and compareHour(p_KHUNGGIO2))
                        and (p_ATD is null or p_ATD='' or UPPER(TRIM(p_ATD)) = 'ATD' or UPPER(a.ATD) LIKE '%' || UPPER(TRIM(p_ATD)) || '%')
                        and (p_ATA is null or p_ATA='' or compareHour(a.ATA) between compareHour(p_KHUNGGIO1) and compareHour(p_KHUNGGIO2))
                        and (p_ATA is null or p_ATA='' or UPPER(TRIM(p_ATA)) = 'ATA' or UPPER(a.ATA) LIKE '%' || UPPER(TRIM(p_ATA)) || '%')
                        and (p_LETTER_TYPE is null or p_LETTER_TYPE=''  or a.LETTER_TYPE = p_LETTER_TYPE)
                        and (p_ROUTE is null or p_ROUTE=''  or  regexp_like (UPPER(ROUTE),UPPER(p_ROUTE)))
                        and (p_ROUTE_TT is null or p_ROUTE_TT=''  or  regexp_like (UPPER(ROUTE_TT),UPPER(p_ROUTE_TT)))
                         --and (a.FROM_AIRP like 'VV%' AND a.TO_AIRP like 'VV%')                        
                       
                        and (UPPER(a.OPER_ID) IN ('BAV','HVN','VJC','PIC','VFC','HAI','SPQ', 'VAG','VNC', 'VNB', 'VNA'))
                        --and (ROUTE IS NOT NULL)
                        --and (ROUTE_TT IS NOT NULL)
                        --and isaccess=1
                        --and T_DAY_FLIGHTS.STATUS IN (3)
                        --and  hasperm=1
                           order by a.DateUpdate DESC                        
                    )g )d
                left join M_CRAFT_TYPE c on d.Craft_ID = c.CRAFT_ID  
                --left join T_DAY_FLIGHTS t on d.FLIGHT_ID = t.FLIGHT_ID 
            )
                where rnum between p_RowStart and p_RowFinish
                    order by DateUpdate DESC;

                ELSE
                     select Count(*) into rnumber
                    
                    --(select T_DAY_FLIGHTS.VIA from T_DAY_FLIGHTS where T_DAY_FLIGHTS.FLIGHT_ID = a.FLIGHT_ID) VIAGOC,
                    --m.LETTER_TYPE 
                    from T_DAY_FLIGHTS_GOINGON a
                        --left join T_REALPLAN_LETTER m on  m.flight_id_cus = a.id and m.isselect =1
                        where (p_FLIGHTNBR is null or p_FLIGHTNBR='' or UPPER(a.FLIGHTNBR) like '%'||UPPER(p_FLIGHTNBR)||'%' )
                       -- and (p_STATUS is null or p_STATUS='' or p_STATUS='0' or UPPER(STATUS) like UPPER('%'||p_STATUS||'%') )
                     --and (p_STT is null or p_STT='' or MOVEFINISH in(0,1) and a.MOVEFINISH like '%'||UPPER(p_STT)||'%')
                        and (p_PERMTYPE is null or p_PERMTYPE='' or UPPER(a.PERMTYPE) = UPPER(p_PERMTYPE))
                        and (p_PURPOSE is null or p_PURPOSE='' or UPPER(a.PURPOSE) like UPPER('%'||p_PURPOSE||'%' ))
                        and (p_TO_AIRP is null or p_TO_AIRP='' or UPPER(TRIM(a.TO_AIRP)) LIKE '%' || UPPER(TRIM(p_TO_AIRP)) || '%')
                        and (p_PLAN_STATUS is null or p_PLAN_STATUS='' or a.PLAN_STATUS like '%'||p_PLAN_STATUS||'%' )
                        and (p_DOF is null or p_DOF='' or to_date(a.dof) = to_date(p_DOF) )
                        and (p_REGISTRATION is null or p_REGISTRATION='' or UPPER(a.REGISTRATION) like UPPER('%'||p_REGISTRATION||'%') )
                        and (p_REMARK is null or p_REMARK='' or UPPER(a.REMARK) like UPPER('%'||p_REMARK||'%') )
                        and (p_NBR is null or p_NBR='' or UPPER(a.NBR) like UPPER('%'||p_NBR||'%' ))
                        and (p_CRAFT_ID is null or p_CRAFT_ID='' or p_CRAFT_ID=0 or a.CRAFT_ID = p_CRAFT_ID)
                        and (p_VALIDHOURS is null or p_VALIDHOURS='' or p_VALIDHOURS=0 or a.VALIDHOURS = p_VALIDHOURS)
                        and (p_CRAFT_TYPE is null or p_CRAFT_TYPE='' or UPPER(a.CRAFT_TYPE) like UPPER('%'||p_CRAFT_TYPE||'%' ))
                        --and (p_DATE_OLD is null or p_DATE_OLD='' or to_date(DATE_OLD) = to_date(p_DATE_OLD) )

                        and (p_VIA is null or p_VIA='' or UPPER(a.VIA) like UPPER('%'||p_VIA||'%' ))
                        and (p_OPER_ID is null or p_OPER_ID='' or a.OPER_ID like '%'||p_OPER_ID||'%' )
                        and (p_CODE is null or p_CODE='' or a.CODE like '%'||p_CODE||'%' )
                        and (p_PERMNBR is null or p_PERMNBR='' or UPPER(a.PERMNBR) like '%'|| UPPER(p_PERMNBR)||'%' )
                        and (p_FROM_AIRP is null or p_FROM_AIRP='' or UPPER(TRIM(a.FROM_AIRP)) LIKE '%' || UPPER(TRIM(p_FROM_AIRP)) || '%')
                        and (p_To_AIRP is null or p_To_AIRP='' or UPPER(TRIM(a.TO_AIRP)) LIKE '%' || UPPER(TRIM(p_TO_AIRP)) || '%')
                        --and (FLIGHTDATE = to_date('18-04-2018','dd-mm-yyyy' ))
                        and (p_FLIGHTDATE is null or p_FLIGHTDATE='' or a.FLIGHTDATE = p_FLIGHTDATE )
                        and (p_ETA is null or p_ETA='' or compareHour(a.ETA) between compareHour(p_KHUNGGIO1) and compareHour(p_KHUNGGIO2))
                        and (p_ETA is null or p_ETA='' or UPPER(TRIM(p_ETA)) = 'ETA' or UPPER(a.ETA) LIKE '%' || UPPER(TRIM(p_ETA)) || '%')
                        and (p_ETD is null or p_ETD ='' or compareHour(a.ETD) between compareHour(p_KHUNGGIO1) and compareHour(p_KHUNGGIO2))
                        and (p_ETD is null or p_ETD ='' or UPPER(TRIM(p_ETD)) = 'ETD' or UPPER(a.ETD) LIKE '%' || UPPER(TRIM(p_ETD)) || '%')
                        and (p_PTD is null or p_PTD='' or UPPER(a.EOBT) LIKE '%' || UPPER(TRIM(p_PTD)) || '%')
                        and (p_ATD is null or p_ATD='' or compareHour(a.ATD) between compareHour(p_KHUNGGIO1) and compareHour(p_KHUNGGIO2))
                        and (p_ATD is null or p_ATD='' or UPPER(TRIM(p_ATD)) = 'ATD' or UPPER(a.ATD) LIKE '%' || UPPER(TRIM(p_ATD)) || '%')
                        and (p_ATA is null or p_ATA='' or compareHour(a.ATA) between compareHour(p_KHUNGGIO1) and compareHour(p_KHUNGGIO2))
                        and (p_ATA is null or p_ATA='' or UPPER(TRIM(p_ATA)) = 'ATA' or UPPER(a.ATA) LIKE '%' || UPPER(TRIM(p_ATA)) || '%')
                        and (p_LETTER_TYPE is null or p_LETTER_TYPE=''  or a.LETTER_TYPE = p_LETTER_TYPE)
                        and (p_ROUTE is null or p_ROUTE=''  or  regexp_like (UPPER(ROUTE),UPPER(p_ROUTE)))
                        and (p_ROUTE_TT is null or p_ROUTE_TT=''  or  regexp_like (UPPER(ROUTE_TT),UPPER(p_ROUTE_TT)))
                        --and (a.FROM_AIRP like 'VV%' AND a.TO_AIRP like 'VV%')                        
                       
                        and (UPPER(a.OPER_ID) IN ('BAV','HVN','VJC','PIC','VFC','HAI','SPQ', 'VAG','VNC', 'VNB', 'VNA'))
                        --and (ROUTE IS NOT NULL)
                        --and (ROUTE_TT IS NOT NULL)
                        --and isaccess=1
                        --and T_DAY_FLIGHTS.STATUS IN (3)
                        --and  hasperm=1
                            --order by a.DateUpdate desc;
                            order by a.DateUpdate DESC ;
                            
                            --for update skip locked;
            
            
            
            open P_OUT_CURSOR for 
            select * from (
            select d.*
            ,c.MA as CRAFT_T
            ,(select T_DAY_FLIGHTS.VIA from T_DAY_FLIGHTS where T_DAY_FLIGHTS.FLIGHT_ID = d.FLIGHT_ID) VIAGOC
            --,t.via VIAGOC
                from (
                    select g.*,rnumber as SumRecord, rownum as rnum from(
                    select  a.*--,
                    
                    --(select T_DAY_FLIGHTS.VIA from T_DAY_FLIGHTS where T_DAY_FLIGHTS.FLIGHT_ID = a.FLIGHT_ID) VIAGOC,
                    --m.LETTER_TYPE 
                    from T_DAY_FLIGHTS_GOINGON a
                        --left join T_REALPLAN_LETTER m on  m.flight_id_cus = a.id and m.isselect =1
                        where (p_FLIGHTNBR is null or p_FLIGHTNBR='' or UPPER(a.FLIGHTNBR) like '%'||UPPER(p_FLIGHTNBR)||'%' )
                       -- and (p_STATUS is null or p_STATUS='' or p_STATUS='0' or UPPER(STATUS) like UPPER('%'||p_STATUS||'%') )
                     --and (p_STT is null or p_STT='' or MOVEFINISH in(0,1) and a.MOVEFINISH like '%'||UPPER(p_STT)||'%')
                        and (p_PERMTYPE is null or p_PERMTYPE='' or UPPER(a.PERMTYPE) = UPPER(p_PERMTYPE))
                        and (p_PURPOSE is null or p_PURPOSE='' or UPPER(a.PURPOSE) like UPPER('%'||p_PURPOSE||'%' ))
                        and (p_TO_AIRP is null or p_TO_AIRP='' or UPPER(TRIM(a.TO_AIRP)) LIKE '%' || UPPER(TRIM(p_TO_AIRP)) || '%')
                        and (p_PLAN_STATUS is null or p_PLAN_STATUS='' or a.PLAN_STATUS like '%'||p_PLAN_STATUS||'%' )
                        and (p_DOF is null or p_DOF='' or to_date(a.dof) = to_date(p_DOF) )
                        and (p_REGISTRATION is null or p_REGISTRATION='' or UPPER(a.REGISTRATION) like UPPER('%'||p_REGISTRATION||'%') )
                        and (p_REMARK is null or p_REMARK='' or UPPER(a.REMARK) like UPPER('%'||p_REMARK||'%') )
                        and (p_NBR is null or p_NBR='' or UPPER(a.NBR) like UPPER('%'||p_NBR||'%' ))
                        and (p_CRAFT_ID is null or p_CRAFT_ID='' or p_CRAFT_ID=0 or a.CRAFT_ID = p_CRAFT_ID)
                        and (p_VALIDHOURS is null or p_VALIDHOURS='' or p_VALIDHOURS=0 or a.VALIDHOURS = p_VALIDHOURS)
                        and (p_CRAFT_TYPE is null or p_CRAFT_TYPE='' or UPPER(a.CRAFT_TYPE) like UPPER('%'||p_CRAFT_TYPE||'%' ))
                        --and (p_DATE_OLD is null or p_DATE_OLD='' or to_date(DATE_OLD) = to_date(p_DATE_OLD) )

                        and (p_VIA is null or p_VIA='' or UPPER(a.VIA) like UPPER('%'||p_VIA||'%' ))
                        and (p_OPER_ID is null or p_OPER_ID='' or a.OPER_ID like '%'||p_OPER_ID||'%' )
                        and (p_CODE is null or p_CODE='' or a.CODE like '%'||p_CODE||'%' )
                        and (p_PERMNBR is null or p_PERMNBR='' or UPPER(a.PERMNBR) like '%'|| UPPER(p_PERMNBR)||'%' )
                        and (p_FROM_AIRP is null or p_FROM_AIRP='' or UPPER(TRIM(a.FROM_AIRP)) LIKE '%' || UPPER(TRIM(p_FROM_AIRP)) || '%')
                        and (p_To_AIRP is null or p_To_AIRP='' or UPPER(TRIM(a.TO_AIRP)) LIKE '%' || UPPER(TRIM(p_TO_AIRP)) || '%')
                        --and (FLIGHTDATE = to_date('18-04-2018','dd-mm-yyyy' ))
                        and (p_FLIGHTDATE is null or p_FLIGHTDATE='' or a.FLIGHTDATE = p_FLIGHTDATE )
                        and (p_ETA is null or p_ETA='' or compareHour(a.ETA) between compareHour(p_KHUNGGIO1) and compareHour(p_KHUNGGIO2))
                        and (p_ETA is null or p_ETA='' or UPPER(TRIM(p_ETA)) = 'ETA' or UPPER(a.ETA) LIKE '%' || UPPER(TRIM(p_ETA)) || '%')
                        and (p_ETD is null or p_ETD ='' or compareHour(a.ETD) between compareHour(p_KHUNGGIO1) and compareHour(p_KHUNGGIO2))
                        and (p_ETD is null or p_ETD ='' or UPPER(TRIM(p_ETD)) = 'ETD' or UPPER(a.ETD) LIKE '%' || UPPER(TRIM(p_ETD)) || '%')
                        and (p_PTD is null or p_PTD='' or UPPER(a.EOBT) LIKE '%' || UPPER(TRIM(p_PTD)) || '%')
                        and (p_ATD is null or p_ATD='' or compareHour(a.ATD) between compareHour(p_KHUNGGIO1) and compareHour(p_KHUNGGIO2))
                        and (p_ATD is null or p_ATD='' or UPPER(TRIM(p_ATD)) = 'ATD' or UPPER(a.ATD) LIKE '%' || UPPER(TRIM(p_ATD)) || '%')
                        and (p_ATA is null or p_ATA='' or compareHour(a.ATA) between compareHour(p_KHUNGGIO1) and compareHour(p_KHUNGGIO2))
                        and (p_ATA is null or p_ATA='' or UPPER(TRIM(p_ATA)) = 'ATA' or UPPER(a.ATA) LIKE '%' || UPPER(TRIM(p_ATA)) || '%')
                        and (p_LETTER_TYPE is null or p_LETTER_TYPE=''  or a.LETTER_TYPE = p_LETTER_TYPE)
                        and (p_ROUTE is null or p_ROUTE=''  or  regexp_like (UPPER(ROUTE),UPPER(p_ROUTE)))
                        and (p_ROUTE_TT is null or p_ROUTE_TT=''  or  regexp_like (UPPER(ROUTE_TT),UPPER(p_ROUTE_TT)))
                         --and (a.FROM_AIRP like 'VV%' AND a.TO_AIRP like 'VV%')                        
                       
                        and (UPPER(a.OPER_ID) IN ('BAV','HVN','VJC','PIC','VFC','HAI','SPQ', 'VAG','VNC', 'VNB', 'VNA'))
                        --and (ROUTE IS NOT NULL)
                        --and (ROUTE_TT IS NOT NULL)
                        --and isaccess=1
                        --and T_DAY_FLIGHTS.STATUS IN (3)
                        --and  hasperm=1
                            order by a.DateUpdate DESC                        
                    )g )d
                left join M_CRAFT_TYPE c on d.Craft_ID = c.CRAFT_ID  
                --left join T_DAY_FLIGHTS t on d.FLIGHT_ID = t.FLIGHT_ID 
            )
                where rnum between p_RowStart and p_RowFinish
                    order by DateUpdate ASC;
            END IF;

                 
           
            --Day la QT
            ELSIF (p_FLIGHT_TYPE='QT') then

                IF (p_STT='0') then 
                   
                    select Count(*) into rnumber
                    
                    --(select T_DAY_FLIGHTS.VIA from T_DAY_FLIGHTS where T_DAY_FLIGHTS.FLIGHT_ID = a.FLIGHT_ID) VIAGOC,
                    --m.LETTER_TYPE 
                    from T_DAY_FLIGHTS_GOINGON a
                        --left join T_REALPLAN_LETTER m on  m.flight_id_cus = a.id and m.isselect =1
                        where (p_FLIGHTNBR is null or p_FLIGHTNBR='' or UPPER(a.FLIGHTNBR) like '%'||UPPER(p_FLIGHTNBR)||'%' )
                       -- and (p_STATUS is null or p_STATUS='' or p_STATUS='0' or UPPER(STATUS) like UPPER('%'||p_STATUS||'%') )
                        and (
                            p_STT = CASE
                                WHEN a.FLIGHT_ID IS NOT NULL
                                 AND (
                                        NVL(UPPER(TRIM(a.LETTER_TYPE)), '#') = 'CNL'
                                     OR UPPER(NVL(a.REMARK, '#')) LIKE '%CNL%'
                                     OR (
                                            NVL(UPPER(TRIM(a.FROM_AIRP)), '#') LIKE 'VV%'
                                        AND NVL(UPPER(TRIM(a.TO_AIRP)), '#') LIKE 'VV%'
                                        AND TRIM(a.ATD) IS NOT NULL
                                        AND TRIM(a.ATA) IS NOT NULL
                                     )
                                     OR (
                                            NVL(UPPER(TRIM(a.PERMTYPE)), '#') = 'LD'
                                        AND NVL(UPPER(TRIM(a.FROM_AIRP)), '#') LIKE 'VV%'
                                        AND TRIM(a.TO_AIRP) IS NOT NULL
                                        AND UPPER(TRIM(a.TO_AIRP)) NOT LIKE 'VV%'
                                        AND TRIM(a.ATD) IS NOT NULL
                                     )
                                     OR (
                                            NVL(UPPER(TRIM(a.PERMTYPE)), '#') = 'LD'
                                        AND TRIM(a.FROM_AIRP) IS NOT NULL
                                        AND UPPER(TRIM(a.FROM_AIRP)) NOT LIKE 'VV%'
                                        AND NVL(UPPER(TRIM(a.TO_AIRP)), '#') LIKE 'VV%'
                                        AND TRIM(a.ATA) IS NOT NULL
                                     )
                                 )
                                THEN 1
                                ELSE 0
                            END
                        )
                        and (p_PERMTYPE is null or p_PERMTYPE='' or UPPER(a.PERMTYPE) = UPPER(p_PERMTYPE))
                        and (p_PURPOSE is null or p_PURPOSE='' or UPPER(a.PURPOSE) like UPPER('%'||p_PURPOSE||'%' ))
                        and (p_TO_AIRP is null or p_TO_AIRP='' or UPPER(TRIM(a.TO_AIRP)) LIKE '%' || UPPER(TRIM(p_TO_AIRP)) || '%')
                        and (p_PLAN_STATUS is null or p_PLAN_STATUS='' or a.PLAN_STATUS like '%'||p_PLAN_STATUS||'%' )
                        and (p_DOF is null or p_DOF='' or to_date(a.dof) = to_date(p_DOF) )
                        and (p_REGISTRATION is null or p_REGISTRATION='' or UPPER(a.REGISTRATION) like UPPER('%'||p_REGISTRATION||'%') )
                        and (p_REMARK is null or p_REMARK='' or UPPER(a.REMARK) like UPPER('%'||p_REMARK||'%') )
                        and (p_NBR is null or p_NBR='' or UPPER(a.NBR) like UPPER('%'||p_NBR||'%' ))
                        and (p_CRAFT_ID is null or p_CRAFT_ID='' or p_CRAFT_ID=0 or a.CRAFT_ID = p_CRAFT_ID)
                        and (p_VALIDHOURS is null or p_VALIDHOURS='' or p_VALIDHOURS=0 or a.VALIDHOURS = p_VALIDHOURS)
                        and (p_CRAFT_TYPE is null or p_CRAFT_TYPE='' or UPPER(a.CRAFT_TYPE) like UPPER('%'||p_CRAFT_TYPE||'%' ))
                        --and (p_DATE_OLD is null or p_DATE_OLD='' or to_date(DATE_OLD) = to_date(p_DATE_OLD) )

                        and (p_VIA is null or p_VIA='' or UPPER(a.VIA) like UPPER('%'||p_VIA||'%' ))
                        and (p_OPER_ID is null or p_OPER_ID='' or a.OPER_ID like '%'||p_OPER_ID||'%' )
                        and (p_CODE is null or p_CODE='' or a.CODE like '%'||p_CODE||'%' )
                        and (p_PERMNBR is null or p_PERMNBR='' or UPPER(a.PERMNBR) like '%'|| UPPER(p_PERMNBR)||'%' )
                        and (p_FROM_AIRP is null or p_FROM_AIRP='' or UPPER(TRIM(a.FROM_AIRP)) LIKE '%' || UPPER(TRIM(p_FROM_AIRP)) || '%')
                        and (p_To_AIRP is null or p_To_AIRP='' or UPPER(TRIM(a.TO_AIRP)) LIKE '%' || UPPER(TRIM(p_TO_AIRP)) || '%')
                        --and (FLIGHTDATE = to_date('18-04-2018','dd-mm-yyyy' ))
                        and (p_FLIGHTDATE is null or p_FLIGHTDATE='' or a.FLIGHTDATE = p_FLIGHTDATE )
                        and (p_ETA is null or p_ETA='' or compareHour(a.ETA) between compareHour(p_KHUNGGIO1) and compareHour(p_KHUNGGIO2))
                        and (p_ETA is null or p_ETA='' or UPPER(TRIM(p_ETA)) = 'ETA' or UPPER(a.ETA) LIKE '%' || UPPER(TRIM(p_ETA)) || '%')
                        and (p_ETD is null or p_ETD ='' or compareHour(a.ETD) between compareHour(p_KHUNGGIO1) and compareHour(p_KHUNGGIO2))
                        and (p_ETD is null or p_ETD ='' or UPPER(TRIM(p_ETD)) = 'ETD' or UPPER(a.ETD) LIKE '%' || UPPER(TRIM(p_ETD)) || '%')
                        and (p_PTD is null or p_PTD='' or UPPER(a.EOBT) LIKE '%' || UPPER(TRIM(p_PTD)) || '%')
                        and (p_ATD is null or p_ATD='' or compareHour(a.ATD) between compareHour(p_KHUNGGIO1) and compareHour(p_KHUNGGIO2))
                        and (p_ATD is null or p_ATD='' or UPPER(TRIM(p_ATD)) = 'ATD' or UPPER(a.ATD) LIKE '%' || UPPER(TRIM(p_ATD)) || '%')
                        and (p_ATA is null or p_ATA='' or compareHour(a.ATA) between compareHour(p_KHUNGGIO1) and compareHour(p_KHUNGGIO2))
                        and (p_ATA is null or p_ATA='' or UPPER(TRIM(p_ATA)) = 'ATA' or UPPER(a.ATA) LIKE '%' || UPPER(TRIM(p_ATA)) || '%')
                        and (p_LETTER_TYPE is null or p_LETTER_TYPE=''  or a.LETTER_TYPE = p_LETTER_TYPE)
                        and (p_ROUTE is null or p_ROUTE=''  or  regexp_like (UPPER(ROUTE),UPPER(p_ROUTE)))
                        and (p_ROUTE_TT is null or p_ROUTE_TT=''  or  regexp_like (UPPER(ROUTE_TT),UPPER(p_ROUTE_TT)))
                        and (UPPER(a.OPER_ID) NOT IN ('BAV','HVN','VJC','PIC','VFC','HAI','SPQ', 'VAG','VNC', 'VNB', 'VNA'))
                        --AND ((OPER_ID IS NULL) OR (REGISTRATION IS NULL) OR (CRAFT_TYPE IS NULL)) 
 --AND ((FROM_AIRP like 'VV%' AND ATD IS NOT NULL)  OR (TO_AIRP like 'VV%' AND ATA IS NOT NULL)) AND (LETTER_TYPE <>'CNL')
                        --and (ROUTE IS NOT NULL)
                        --and (ROUTE_TT IS NOT NULL)
                        --and isaccess=1
                        --and T_DAY_FLIGHTS.STATUS IN (3)
                       -- and  hasperm=1
                            order by a.DateUpdate DESC;
            
            
            
            open P_OUT_CURSOR for 
            select * from (
            select d.*
            ,c.MA as CRAFT_T
            ,(select T_DAY_FLIGHTS.VIA from T_DAY_FLIGHTS where T_DAY_FLIGHTS.FLIGHT_ID = d.FLIGHT_ID) VIAGOC
            --,t.via VIAGOC
                from (
                    select g.*,rnumber as SumRecord, rownum as rnum from(
                    select  a.*--,
                    
                    --(select T_DAY_FLIGHTS.VIA from T_DAY_FLIGHTS where T_DAY_FLIGHTS.FLIGHT_ID = a.FLIGHT_ID) VIAGOC,
                    --m.LETTER_TYPE 
                    from T_DAY_FLIGHTS_GOINGON a
                        --left join T_REALPLAN_LETTER m on  m.flight_id_cus = a.id and m.isselect =1
                        where (p_FLIGHTNBR is null or p_FLIGHTNBR='' or UPPER(a.FLIGHTNBR) like '%'||UPPER(p_FLIGHTNBR)||'%' )
                       -- and (p_STATUS is null or p_STATUS='' or p_STATUS='0' or UPPER(STATUS) like UPPER('%'||p_STATUS||'%') )
                        and (
                            p_STT = CASE
                                WHEN a.FLIGHT_ID IS NOT NULL
                                 AND (
                                        NVL(UPPER(TRIM(a.LETTER_TYPE)), '#') = 'CNL'
                                     OR UPPER(NVL(a.REMARK, '#')) LIKE '%CNL%'
                                     OR (
                                            NVL(UPPER(TRIM(a.FROM_AIRP)), '#') LIKE 'VV%'
                                        AND NVL(UPPER(TRIM(a.TO_AIRP)), '#') LIKE 'VV%'
                                        AND TRIM(a.ATD) IS NOT NULL
                                        AND TRIM(a.ATA) IS NOT NULL
                                     )
                                     OR (
                                            NVL(UPPER(TRIM(a.PERMTYPE)), '#') = 'LD'
                                        AND NVL(UPPER(TRIM(a.FROM_AIRP)), '#') LIKE 'VV%'
                                        AND TRIM(a.TO_AIRP) IS NOT NULL
                                        AND UPPER(TRIM(a.TO_AIRP)) NOT LIKE 'VV%'
                                        AND TRIM(a.ATD) IS NOT NULL
                                     )
                                     OR (
                                            NVL(UPPER(TRIM(a.PERMTYPE)), '#') = 'LD'
                                        AND TRIM(a.FROM_AIRP) IS NOT NULL
                                        AND UPPER(TRIM(a.FROM_AIRP)) NOT LIKE 'VV%'
                                        AND NVL(UPPER(TRIM(a.TO_AIRP)), '#') LIKE 'VV%'
                                        AND TRIM(a.ATA) IS NOT NULL
                                     )
                                 )
                                THEN 1
                                ELSE 0
                            END
                        )
                        and (p_PERMTYPE is null or p_PERMTYPE='' or UPPER(a.PERMTYPE) = UPPER(p_PERMTYPE))
                        and (p_PURPOSE is null or p_PURPOSE='' or UPPER(a.PURPOSE) like UPPER('%'||p_PURPOSE||'%' ))
                        and (p_TO_AIRP is null or p_TO_AIRP='' or UPPER(TRIM(a.TO_AIRP)) LIKE '%' || UPPER(TRIM(p_TO_AIRP)) || '%')
                        and (p_PLAN_STATUS is null or p_PLAN_STATUS='' or a.PLAN_STATUS like '%'||p_PLAN_STATUS||'%' )
                        and (p_DOF is null or p_DOF='' or to_date(a.dof) = to_date(p_DOF) )
                        and (p_REGISTRATION is null or p_REGISTRATION='' or UPPER(a.REGISTRATION) like UPPER('%'||p_REGISTRATION||'%') )
                        and (p_REMARK is null or p_REMARK='' or UPPER(a.REMARK) like UPPER('%'||p_REMARK||'%') )
                        and (p_NBR is null or p_NBR='' or UPPER(a.NBR) like UPPER('%'||p_NBR||'%' ))
                        and (p_CRAFT_ID is null or p_CRAFT_ID='' or p_CRAFT_ID=0 or a.CRAFT_ID = p_CRAFT_ID)
                        and (p_VALIDHOURS is null or p_VALIDHOURS='' or p_VALIDHOURS=0 or a.VALIDHOURS = p_VALIDHOURS)
                        and (p_CRAFT_TYPE is null or p_CRAFT_TYPE='' or UPPER(a.CRAFT_TYPE) like UPPER('%'||p_CRAFT_TYPE||'%' ))
                        --and (p_DATE_OLD is null or p_DATE_OLD='' or to_date(DATE_OLD) = to_date(p_DATE_OLD) )

                        and (p_VIA is null or p_VIA='' or UPPER(a.VIA) like UPPER('%'||p_VIA||'%' ))
                        and (p_OPER_ID is null or p_OPER_ID='' or a.OPER_ID like '%'||p_OPER_ID||'%' )
                        and (p_CODE is null or p_CODE='' or a.CODE like '%'||p_CODE||'%' )
                        and (p_PERMNBR is null or p_PERMNBR='' or UPPER(a.PERMNBR) like '%'|| UPPER(p_PERMNBR)||'%' )
                        and (p_FROM_AIRP is null or p_FROM_AIRP='' or UPPER(TRIM(a.FROM_AIRP)) LIKE '%' || UPPER(TRIM(p_FROM_AIRP)) || '%')
                        and (p_To_AIRP is null or p_To_AIRP='' or UPPER(TRIM(a.TO_AIRP)) LIKE '%' || UPPER(TRIM(p_TO_AIRP)) || '%')
                        --and (FLIGHTDATE = to_date('18-04-2018','dd-mm-yyyy' ))
                        and (p_FLIGHTDATE is null or p_FLIGHTDATE='' or a.FLIGHTDATE = p_FLIGHTDATE )
                        and (p_ETA is null or p_ETA='' or compareHour(a.ETA) between compareHour(p_KHUNGGIO1) and compareHour(p_KHUNGGIO2))
                        and (p_ETA is null or p_ETA='' or UPPER(TRIM(p_ETA)) = 'ETA' or UPPER(a.ETA) LIKE '%' || UPPER(TRIM(p_ETA)) || '%')
                        and (p_ETD is null or p_ETD ='' or compareHour(a.ETD) between compareHour(p_KHUNGGIO1) and compareHour(p_KHUNGGIO2))
                        and (p_ETD is null or p_ETD ='' or UPPER(TRIM(p_ETD)) = 'ETD' or UPPER(a.ETD) LIKE '%' || UPPER(TRIM(p_ETD)) || '%')
                        and (p_PTD is null or p_PTD='' or UPPER(a.EOBT) LIKE '%' || UPPER(TRIM(p_PTD)) || '%')
                        and (p_ATD is null or p_ATD='' or compareHour(a.ATD) between compareHour(p_KHUNGGIO1) and compareHour(p_KHUNGGIO2))
                        and (p_ATD is null or p_ATD='' or UPPER(TRIM(p_ATD)) = 'ATD' or UPPER(a.ATD) LIKE '%' || UPPER(TRIM(p_ATD)) || '%')
                        and (p_ATA is null or p_ATA='' or compareHour(a.ATA) between compareHour(p_KHUNGGIO1) and compareHour(p_KHUNGGIO2))
                        and (p_ATA is null or p_ATA='' or UPPER(TRIM(p_ATA)) = 'ATA' or UPPER(a.ATA) LIKE '%' || UPPER(TRIM(p_ATA)) || '%')
                        and (p_LETTER_TYPE is null or p_LETTER_TYPE=''  or a.LETTER_TYPE = p_LETTER_TYPE)
                        and (p_ROUTE is null or p_ROUTE=''  or  regexp_like (UPPER(ROUTE),UPPER(p_ROUTE)))
                        and (p_ROUTE_TT is null or p_ROUTE_TT=''  or  regexp_like (UPPER(ROUTE_TT),UPPER(p_ROUTE_TT)))
                        --and ((a.FROM_AIRP NOT like 'VV%') or (a.TO_AIRP NOT like 'VV%')) 
                        and (UPPER(a.OPER_ID) NOT IN ('BAV','HVN','VJC','PIC','VFC','HAI','SPQ', 'VAG','VNC', 'VNB', 'VNA'))
                        --AND ((OPER_ID IS NULL) OR (REGISTRATION IS NULL) OR (CRAFT_TYPE IS NULL)) 
 --AND ((FROM_AIRP like 'VV%' AND ATD IS NOT NULL)  OR (TO_AIRP like 'VV%' AND ATA IS NOT NULL)) AND (LETTER_TYPE <>'CNL')
                        --and (ROUTE IS NOT NULL)
                        --and (ROUTE_TT IS NOT NULL)
                        --and isaccess=1
                        --and T_DAY_FLIGHTS.STATUS IN (3)
                        --and  hasperm=1
                            order by a.DateUpdate DESC                            
                    )g )d
                left join M_CRAFT_TYPE c on d.Craft_ID = c.CRAFT_ID  
                --left join T_DAY_FLIGHTS t on d.FLIGHT_ID = t.FLIGHT_ID 
            )
                where rnum between p_RowStart and p_RowFinish
                    order by DateUpdate DESC ;

               ELSIF (p_STT='1') then

                    select Count(*) into rnumber
                    
                    --(select T_DAY_FLIGHTS.VIA from T_DAY_FLIGHTS where T_DAY_FLIGHTS.FLIGHT_ID = a.FLIGHT_ID) VIAGOC,
                    --m.LETTER_TYPE 
                    from T_DAY_FLIGHTS_GOINGON a
                        --left join T_REALPLAN_LETTER m on  m.flight_id_cus = a.id and m.isselect =1
                        where (p_FLIGHTNBR is null or p_FLIGHTNBR='' or UPPER(a.FLIGHTNBR) like '%'||UPPER(p_FLIGHTNBR)||'%' )
                       -- and (p_STATUS is null or p_STATUS='' or p_STATUS='0' or UPPER(STATUS) like UPPER('%'||p_STATUS||'%') )
                    and (
                        p_STT = CASE
                            WHEN a.FLIGHT_ID IS NOT NULL
                             AND (
                                    NVL(UPPER(TRIM(a.LETTER_TYPE)), '#') = 'CNL'
                                 OR UPPER(NVL(a.REMARK, '#')) LIKE '%CNL%'
                                 OR (
                                        NVL(UPPER(TRIM(a.FROM_AIRP)), '#') LIKE 'VV%'
                                    AND NVL(UPPER(TRIM(a.TO_AIRP)), '#') LIKE 'VV%'
                                    AND TRIM(a.ATD) IS NOT NULL
                                    AND TRIM(a.ATA) IS NOT NULL
                                 )
                                 OR (
                                        NVL(UPPER(TRIM(a.PERMTYPE)), '#') = 'LD'
                                    AND NVL(UPPER(TRIM(a.FROM_AIRP)), '#') LIKE 'VV%'
                                    AND TRIM(a.TO_AIRP) IS NOT NULL
                                    AND UPPER(TRIM(a.TO_AIRP)) NOT LIKE 'VV%'
                                    AND TRIM(a.ATD) IS NOT NULL
                                 )
                                 OR (
                                        NVL(UPPER(TRIM(a.PERMTYPE)), '#') = 'LD'
                                    AND TRIM(a.FROM_AIRP) IS NOT NULL
                                    AND UPPER(TRIM(a.FROM_AIRP)) NOT LIKE 'VV%'
                                    AND NVL(UPPER(TRIM(a.TO_AIRP)), '#') LIKE 'VV%'
                                    AND TRIM(a.ATA) IS NOT NULL
                                 )
                             )
                            THEN 1
                            ELSE 0
                        END
                    )
                        and (p_PERMTYPE is null or p_PERMTYPE='' or UPPER(a.PERMTYPE) = UPPER(p_PERMTYPE))
                        and (p_PURPOSE is null or p_PURPOSE='' or UPPER(a.PURPOSE) like UPPER('%'||p_PURPOSE||'%' ))
                        and (p_TO_AIRP is null or p_TO_AIRP='' or UPPER(TRIM(a.TO_AIRP)) LIKE '%' || UPPER(TRIM(p_TO_AIRP)) || '%')
                        and (p_PLAN_STATUS is null or p_PLAN_STATUS='' or a.PLAN_STATUS like '%'||p_PLAN_STATUS||'%' )
                        and (p_DOF is null or p_DOF='' or to_date(a.dof) = to_date(p_DOF) )
                        and (p_REGISTRATION is null or p_REGISTRATION='' or UPPER(a.REGISTRATION) like UPPER('%'||p_REGISTRATION||'%') )
                        and (p_REMARK is null or p_REMARK='' or UPPER(a.REMARK) like UPPER('%'||p_REMARK||'%') )
                        and (p_NBR is null or p_NBR='' or UPPER(a.NBR) like UPPER('%'||p_NBR||'%' ))
                        and (p_CRAFT_ID is null or p_CRAFT_ID='' or p_CRAFT_ID=0 or a.CRAFT_ID = p_CRAFT_ID)
                        and (p_VALIDHOURS is null or p_VALIDHOURS='' or p_VALIDHOURS=0 or a.VALIDHOURS = p_VALIDHOURS)
                        and (p_CRAFT_TYPE is null or p_CRAFT_TYPE='' or UPPER(a.CRAFT_TYPE) like UPPER('%'||p_CRAFT_TYPE||'%' ))
                        --and (p_DATE_OLD is null or p_DATE_OLD='' or to_date(DATE_OLD) = to_date(p_DATE_OLD) )

                        and (p_VIA is null or p_VIA='' or UPPER(a.VIA) like UPPER('%'||p_VIA||'%' ))
                        and (p_OPER_ID is null or p_OPER_ID='' or a.OPER_ID like '%'||p_OPER_ID||'%' )
                        and (p_CODE is null or p_CODE='' or a.CODE like '%'||p_CODE||'%' )
                        and (p_PERMNBR is null or p_PERMNBR='' or UPPER(a.PERMNBR) like '%'|| UPPER(p_PERMNBR)||'%' )
                        and (p_FROM_AIRP is null or p_FROM_AIRP='' or UPPER(TRIM(a.FROM_AIRP)) LIKE '%' || UPPER(TRIM(p_FROM_AIRP)) || '%')
                        and (p_To_AIRP is null or p_To_AIRP='' or UPPER(TRIM(a.TO_AIRP)) LIKE '%' || UPPER(TRIM(p_TO_AIRP)) || '%')
                        --and (FLIGHTDATE = to_date('18-04-2018','dd-mm-yyyy' ))
                        and (p_FLIGHTDATE is null or p_FLIGHTDATE='' or a.FLIGHTDATE = p_FLIGHTDATE )
                        and (p_ETA is null or p_ETA='' or compareHour(a.ETA) between compareHour(p_KHUNGGIO1) and compareHour(p_KHUNGGIO2))
                        and (p_ETA is null or p_ETA='' or UPPER(TRIM(p_ETA)) = 'ETA' or UPPER(a.ETA) LIKE '%' || UPPER(TRIM(p_ETA)) || '%')
                        and (p_ETD is null or p_ETD ='' or compareHour(a.ETD) between compareHour(p_KHUNGGIO1) and compareHour(p_KHUNGGIO2))
                        and (p_ETD is null or p_ETD ='' or UPPER(TRIM(p_ETD)) = 'ETD' or UPPER(a.ETD) LIKE '%' || UPPER(TRIM(p_ETD)) || '%')
                        and (p_PTD is null or p_PTD='' or UPPER(a.EOBT) LIKE '%' || UPPER(TRIM(p_PTD)) || '%')
                        and (p_ATD is null or p_ATD='' or compareHour(a.ATD) between compareHour(p_KHUNGGIO1) and compareHour(p_KHUNGGIO2))
                        and (p_ATD is null or p_ATD='' or UPPER(TRIM(p_ATD)) = 'ATD' or UPPER(a.ATD) LIKE '%' || UPPER(TRIM(p_ATD)) || '%')
                        and (p_ATA is null or p_ATA='' or compareHour(a.ATA) between compareHour(p_KHUNGGIO1) and compareHour(p_KHUNGGIO2))
                        and (p_ATA is null or p_ATA='' or UPPER(TRIM(p_ATA)) = 'ATA' or UPPER(a.ATA) LIKE '%' || UPPER(TRIM(p_ATA)) || '%')
                        and (p_LETTER_TYPE is null or p_LETTER_TYPE=''  or a.LETTER_TYPE = p_LETTER_TYPE)
                        and (p_ROUTE is null or p_ROUTE=''  or  regexp_like (UPPER(ROUTE),UPPER(p_ROUTE)))
                        and (p_ROUTE_TT is null or p_ROUTE_TT=''  or  regexp_like (UPPER(ROUTE_TT),UPPER(p_ROUTE_TT)))
                        --and ((a.FROM_AIRP NOT like 'VV%') or (a.TO_AIRP NOT like 'VV%'))                                               
                        
                        and (UPPER(a.OPER_ID) NOT IN ('BAV','HVN','VJC','PIC','VFC','HAI','SPQ', 'VAG','VNC', 'VNB', 'VNA'))
                        --and (ROUTE IS NOT NULL)
                        --and (ROUTE_TT IS NOT NULL)
                        --and isaccess=1
                        --and T_DAY_FLIGHTS.STATUS IN (3)
                       -- and  hasperm=1
                            order by a.DateUpdate DESC;
            
            
            
            open P_OUT_CURSOR for 
            select * from (
            select d.*
            ,c.MA as CRAFT_T
            ,(select T_DAY_FLIGHTS.VIA from T_DAY_FLIGHTS where T_DAY_FLIGHTS.FLIGHT_ID = d.FLIGHT_ID) VIAGOC
            --,t.via VIAGOC
                from (
                    select g.*,rnumber as SumRecord, rownum as rnum from(
                    select  a.*--,
                    
                    --(select T_DAY_FLIGHTS.VIA from T_DAY_FLIGHTS where T_DAY_FLIGHTS.FLIGHT_ID = a.FLIGHT_ID) VIAGOC,
                    --m.LETTER_TYPE 
                    from T_DAY_FLIGHTS_GOINGON a
                        --left join T_REALPLAN_LETTER m on  m.flight_id_cus = a.id and m.isselect =1
                        where (p_FLIGHTNBR is null or p_FLIGHTNBR='' or UPPER(a.FLIGHTNBR) like '%'||UPPER(p_FLIGHTNBR)||'%' )
                       -- and (p_STATUS is null or p_STATUS='' or p_STATUS='0' or UPPER(STATUS) like UPPER('%'||p_STATUS||'%') )
                     and (
                         p_STT = CASE
                             WHEN a.FLIGHT_ID IS NOT NULL
                              AND (
                                     NVL(UPPER(TRIM(a.LETTER_TYPE)), '#') = 'CNL'
                                  OR UPPER(NVL(a.REMARK, '#')) LIKE '%CNL%'
                                  OR (
                                         NVL(UPPER(TRIM(a.FROM_AIRP)), '#') LIKE 'VV%'
                                     AND NVL(UPPER(TRIM(a.TO_AIRP)), '#') LIKE 'VV%'
                                     AND TRIM(a.ATD) IS NOT NULL
                                     AND TRIM(a.ATA) IS NOT NULL
                                  )
                                  OR (
                                         NVL(UPPER(TRIM(a.PERMTYPE)), '#') = 'LD'
                                     AND NVL(UPPER(TRIM(a.FROM_AIRP)), '#') LIKE 'VV%'
                                     AND TRIM(a.TO_AIRP) IS NOT NULL
                                     AND UPPER(TRIM(a.TO_AIRP)) NOT LIKE 'VV%'
                                     AND TRIM(a.ATD) IS NOT NULL
                                  )
                                  OR (
                                         NVL(UPPER(TRIM(a.PERMTYPE)), '#') = 'LD'
                                     AND TRIM(a.FROM_AIRP) IS NOT NULL
                                     AND UPPER(TRIM(a.FROM_AIRP)) NOT LIKE 'VV%'
                                     AND NVL(UPPER(TRIM(a.TO_AIRP)), '#') LIKE 'VV%'
                                     AND TRIM(a.ATA) IS NOT NULL
                                  )
                              )
                             THEN 1
                             ELSE 0
                         END
                     )
                        and (p_PERMTYPE is null or p_PERMTYPE='' or UPPER(a.PERMTYPE) = UPPER(p_PERMTYPE))
                        and (p_PURPOSE is null or p_PURPOSE='' or UPPER(a.PURPOSE) like UPPER('%'||p_PURPOSE||'%' ))
                        and (p_TO_AIRP is null or p_TO_AIRP='' or UPPER(TRIM(a.TO_AIRP)) LIKE '%' || UPPER(TRIM(p_TO_AIRP)) || '%')
                        and (p_PLAN_STATUS is null or p_PLAN_STATUS='' or a.PLAN_STATUS like '%'||p_PLAN_STATUS||'%' )
                        and (p_DOF is null or p_DOF='' or to_date(a.dof) = to_date(p_DOF) )
                        and (p_REGISTRATION is null or p_REGISTRATION='' or UPPER(a.REGISTRATION) like UPPER('%'||p_REGISTRATION||'%') )
                        and (p_REMARK is null or p_REMARK='' or UPPER(a.REMARK) like UPPER('%'||p_REMARK||'%') )
                        and (p_NBR is null or p_NBR='' or UPPER(a.NBR) like UPPER('%'||p_NBR||'%' ))
                        and (p_CRAFT_ID is null or p_CRAFT_ID='' or p_CRAFT_ID=0 or a.CRAFT_ID = p_CRAFT_ID)
                        and (p_VALIDHOURS is null or p_VALIDHOURS='' or p_VALIDHOURS=0 or a.VALIDHOURS = p_VALIDHOURS)
                        and (p_CRAFT_TYPE is null or p_CRAFT_TYPE='' or UPPER(a.CRAFT_TYPE) like UPPER('%'||p_CRAFT_TYPE||'%' ))
                        --and (p_DATE_OLD is null or p_DATE_OLD='' or to_date(DATE_OLD) = to_date(p_DATE_OLD) )

                        and (p_VIA is null or p_VIA='' or UPPER(a.VIA) like UPPER('%'||p_VIA||'%' ))
                        and (p_OPER_ID is null or p_OPER_ID='' or a.OPER_ID like '%'||p_OPER_ID||'%' )
                        and (p_CODE is null or p_CODE='' or a.CODE like '%'||p_CODE||'%' )
                        and (p_PERMNBR is null or p_PERMNBR='' or UPPER(a.PERMNBR) like '%'|| UPPER(p_PERMNBR)||'%' )
                        and (p_FROM_AIRP is null or p_FROM_AIRP='' or UPPER(TRIM(a.FROM_AIRP)) LIKE '%' || UPPER(TRIM(p_FROM_AIRP)) || '%')
                        and (p_To_AIRP is null or p_To_AIRP='' or UPPER(TRIM(a.TO_AIRP)) LIKE '%' || UPPER(TRIM(p_TO_AIRP)) || '%')
                        --and (FLIGHTDATE = to_date('18-04-2018','dd-mm-yyyy' ))
                        and (p_FLIGHTDATE is null or p_FLIGHTDATE='' or a.FLIGHTDATE = p_FLIGHTDATE )
                        and (p_ETA is null or p_ETA='' or compareHour(a.ETA) between compareHour(p_KHUNGGIO1) and compareHour(p_KHUNGGIO2))
                        and (p_ETA is null or p_ETA='' or UPPER(TRIM(p_ETA)) = 'ETA' or UPPER(a.ETA) LIKE '%' || UPPER(TRIM(p_ETA)) || '%')
                        and (p_ETD is null or p_ETD ='' or compareHour(a.ETD) between compareHour(p_KHUNGGIO1) and compareHour(p_KHUNGGIO2))
                        and (p_ETD is null or p_ETD ='' or UPPER(TRIM(p_ETD)) = 'ETD' or UPPER(a.ETD) LIKE '%' || UPPER(TRIM(p_ETD)) || '%')
                        and (p_PTD is null or p_PTD='' or UPPER(a.EOBT) LIKE '%' || UPPER(TRIM(p_PTD)) || '%')
                        and (p_ATD is null or p_ATD='' or compareHour(a.ATD) between compareHour(p_KHUNGGIO1) and compareHour(p_KHUNGGIO2))
                        and (p_ATD is null or p_ATD='' or UPPER(TRIM(p_ATD)) = 'ATD' or UPPER(a.ATD) LIKE '%' || UPPER(TRIM(p_ATD)) || '%')
                        and (p_ATA is null or p_ATA='' or compareHour(a.ATA) between compareHour(p_KHUNGGIO1) and compareHour(p_KHUNGGIO2))
                        and (p_ATA is null or p_ATA='' or UPPER(TRIM(p_ATA)) = 'ATA' or UPPER(a.ATA) LIKE '%' || UPPER(TRIM(p_ATA)) || '%')
                        and (p_LETTER_TYPE is null or p_LETTER_TYPE=''  or a.LETTER_TYPE = p_LETTER_TYPE)
                        and (p_ROUTE is null or p_ROUTE=''  or  regexp_like (UPPER(ROUTE),UPPER(p_ROUTE)))
                        and (p_ROUTE_TT is null or p_ROUTE_TT=''  or  regexp_like (UPPER(ROUTE_TT),UPPER(p_ROUTE_TT)))
                        --and ((a.FROM_AIRP NOT like 'VV%') or (a.TO_AIRP NOT like 'VV%')) 
                        and (UPPER(a.OPER_ID) NOT IN ('BAV','HVN','VJC','PIC','VFC','HAI','SPQ', 'VAG','VNC', 'VNB', 'VNA'))
                        
                        --and (ROUTE IS NOT NULL)
                        --and (ROUTE_TT IS NOT NULL)
                        --and isaccess=1
                        --and T_DAY_FLIGHTS.STATUS IN (3)
                        --and  hasperm=1
                            order by a.DateUpdate DESC                            
                    )g )d
                left join M_CRAFT_TYPE c on d.Craft_ID = c.CRAFT_ID  
                --left join T_DAY_FLIGHTS t on d.FLIGHT_ID = t.FLIGHT_ID 
            )
                where rnum between p_RowStart and p_RowFinish
                    order by DateUpdate DESC ;
                 

                ELSE
                    select Count(*) into rnumber
                    
                    --(select T_DAY_FLIGHTS.VIA from T_DAY_FLIGHTS where T_DAY_FLIGHTS.FLIGHT_ID = a.FLIGHT_ID) VIAGOC,
                    --m.LETTER_TYPE 
                    from T_DAY_FLIGHTS_GOINGON a
                        --left join T_REALPLAN_LETTER m on  m.flight_id_cus = a.id and m.isselect =1
                        where (p_FLIGHTNBR is null or p_FLIGHTNBR='' or UPPER(a.FLIGHTNBR) like '%'||UPPER(p_FLIGHTNBR)||'%' )
                       -- and (p_STATUS is null or p_STATUS='' or p_STATUS='0' or UPPER(STATUS) like UPPER('%'||p_STATUS||'%') )
                    --and (p_STT is null or p_STT='' or MOVEFINISH in(0,1) and a.MOVEFINISH like '%'||UPPER(p_STT)||'%')
                        and (p_PERMTYPE is null or p_PERMTYPE='' or UPPER(a.PERMTYPE) = UPPER(p_PERMTYPE))
                        and (p_PURPOSE is null or p_PURPOSE='' or UPPER(a.PURPOSE) like UPPER('%'||p_PURPOSE||'%' ))
                        and (p_TO_AIRP is null or p_TO_AIRP='' or UPPER(TRIM(a.TO_AIRP)) LIKE '%' || UPPER(TRIM(p_TO_AIRP)) || '%')
                        and (p_PLAN_STATUS is null or p_PLAN_STATUS='' or a.PLAN_STATUS like '%'||p_PLAN_STATUS||'%' )
                        and (p_DOF is null or p_DOF='' or to_date(a.dof) = to_date(p_DOF) )
                        and (p_REGISTRATION is null or p_REGISTRATION='' or UPPER(a.REGISTRATION) like UPPER('%'||p_REGISTRATION||'%') )
                        and (p_REMARK is null or p_REMARK='' or UPPER(a.REMARK) like UPPER('%'||p_REMARK||'%') )
                        and (p_NBR is null or p_NBR='' or UPPER(a.NBR) like UPPER('%'||p_NBR||'%' ))
                        and (p_CRAFT_ID is null or p_CRAFT_ID='' or p_CRAFT_ID=0 or a.CRAFT_ID = p_CRAFT_ID)
                        and (p_VALIDHOURS is null or p_VALIDHOURS='' or p_VALIDHOURS=0 or a.VALIDHOURS = p_VALIDHOURS)
                        and (p_CRAFT_TYPE is null or p_CRAFT_TYPE='' or UPPER(a.CRAFT_TYPE) like UPPER('%'||p_CRAFT_TYPE||'%' ))
                        --and (p_DATE_OLD is null or p_DATE_OLD='' or to_date(DATE_OLD) = to_date(p_DATE_OLD) )

                        and (p_VIA is null or p_VIA='' or UPPER(a.VIA) like UPPER('%'||p_VIA||'%' ))
                        and (p_OPER_ID is null or p_OPER_ID='' or a.OPER_ID like '%'||p_OPER_ID||'%' )
                        and (p_CODE is null or p_CODE='' or a.CODE like '%'||p_CODE||'%' )
                        and (p_PERMNBR is null or p_PERMNBR='' or UPPER(a.PERMNBR) like '%'|| UPPER(p_PERMNBR)||'%' )
                        and (p_FROM_AIRP is null or p_FROM_AIRP='' or UPPER(TRIM(a.FROM_AIRP)) LIKE '%' || UPPER(TRIM(p_FROM_AIRP)) || '%')
                        and (p_To_AIRP is null or p_To_AIRP='' or UPPER(TRIM(a.TO_AIRP)) LIKE '%' || UPPER(TRIM(p_TO_AIRP)) || '%')
                        --and (FLIGHTDATE = to_date('18-04-2018','dd-mm-yyyy' ))
                        and (p_FLIGHTDATE is null or p_FLIGHTDATE='' or a.FLIGHTDATE = p_FLIGHTDATE )
                        and (p_ETA is null or p_ETA='' or compareHour(a.ETA) between compareHour(p_KHUNGGIO1) and compareHour(p_KHUNGGIO2))
                        and (p_ETA is null or p_ETA='' or UPPER(TRIM(p_ETA)) = 'ETA' or UPPER(a.ETA) LIKE '%' || UPPER(TRIM(p_ETA)) || '%')
                        and (p_ETD is null or p_ETD ='' or compareHour(a.ETD) between compareHour(p_KHUNGGIO1) and compareHour(p_KHUNGGIO2))
                        and (p_ETD is null or p_ETD ='' or UPPER(TRIM(p_ETD)) = 'ETD' or UPPER(a.ETD) LIKE '%' || UPPER(TRIM(p_ETD)) || '%')
                        and (p_PTD is null or p_PTD='' or UPPER(a.EOBT) LIKE '%' || UPPER(TRIM(p_PTD)) || '%')
                        and (p_ATD is null or p_ATD='' or compareHour(a.ATD) between compareHour(p_KHUNGGIO1) and compareHour(p_KHUNGGIO2))
                        and (p_ATD is null or p_ATD='' or UPPER(TRIM(p_ATD)) = 'ATD' or UPPER(a.ATD) LIKE '%' || UPPER(TRIM(p_ATD)) || '%')
                        and (p_ATA is null or p_ATA='' or compareHour(a.ATA) between compareHour(p_KHUNGGIO1) and compareHour(p_KHUNGGIO2))
                        and (p_ATA is null or p_ATA='' or UPPER(TRIM(p_ATA)) = 'ATA' or UPPER(a.ATA) LIKE '%' || UPPER(TRIM(p_ATA)) || '%')
                        and (p_LETTER_TYPE is null or p_LETTER_TYPE=''  or a.LETTER_TYPE = p_LETTER_TYPE)
                        and (p_ROUTE is null or p_ROUTE=''  or  regexp_like (UPPER(ROUTE),UPPER(p_ROUTE)))
                        and (p_ROUTE_TT is null or p_ROUTE_TT=''  or  regexp_like (UPPER(ROUTE_TT),UPPER(p_ROUTE_TT)))
                        --and ((a.FROM_AIRP NOT like 'VV%') or (a.TO_AIRP NOT like 'VV%'))                                               
                        
                        and (UPPER(a.OPER_ID) NOT IN ('BAV','HVN','VJC','PIC','VFC','HAI','SPQ', 'VAG','VNC', 'VNB', 'VNA'))
                        --and (ROUTE IS NOT NULL)
                        --and (ROUTE_TT IS NOT NULL)
                        --and isaccess=1
                        --and T_DAY_FLIGHTS.STATUS IN (3)
                       -- and  hasperm=1
                            order by a.DateUpdate DESC;
            
            
            
            open P_OUT_CURSOR for 
            select * from (
            select d.*
            ,c.MA as CRAFT_T
            ,(select T_DAY_FLIGHTS.VIA from T_DAY_FLIGHTS where T_DAY_FLIGHTS.FLIGHT_ID = d.FLIGHT_ID) VIAGOC
            --,t.via VIAGOC
                from (
                    select g.*,rnumber as SumRecord, rownum as rnum from(
                    select  a.*--,
                    
                    --(select T_DAY_FLIGHTS.VIA from T_DAY_FLIGHTS where T_DAY_FLIGHTS.FLIGHT_ID = a.FLIGHT_ID) VIAGOC,
                    --m.LETTER_TYPE 
                    from T_DAY_FLIGHTS_GOINGON a
                        --left join T_REALPLAN_LETTER m on  m.flight_id_cus = a.id and m.isselect =1
                        where (p_FLIGHTNBR is null or p_FLIGHTNBR='' or UPPER(a.FLIGHTNBR) like '%'||UPPER(p_FLIGHTNBR)||'%' )
                       -- and (p_STATUS is null or p_STATUS='' or p_STATUS='0' or UPPER(STATUS) like UPPER('%'||p_STATUS||'%') )
                     --and (p_STT is null or p_STT='' or MOVEFINISH in(0,1) and a.MOVEFINISH like '%'||UPPER(p_STT)||'%')
                        and (p_PERMTYPE is null or p_PERMTYPE='' or UPPER(a.PERMTYPE) = UPPER(p_PERMTYPE))
                        and (p_PURPOSE is null or p_PURPOSE='' or UPPER(a.PURPOSE) like UPPER('%'||p_PURPOSE||'%' ))
                        and (p_TO_AIRP is null or p_TO_AIRP='' or UPPER(TRIM(a.TO_AIRP)) LIKE '%' || UPPER(TRIM(p_TO_AIRP)) || '%')
                        and (p_PLAN_STATUS is null or p_PLAN_STATUS='' or a.PLAN_STATUS like '%'||p_PLAN_STATUS||'%' )
                        and (p_DOF is null or p_DOF='' or to_date(a.dof) = to_date(p_DOF) )
                        and (p_REGISTRATION is null or p_REGISTRATION='' or UPPER(a.REGISTRATION) like UPPER('%'||p_REGISTRATION||'%') )
                        and (p_REMARK is null or p_REMARK='' or UPPER(a.REMARK) like UPPER('%'||p_REMARK||'%') )
                        and (p_NBR is null or p_NBR='' or UPPER(a.NBR) like UPPER('%'||p_NBR||'%' ))
                        and (p_CRAFT_ID is null or p_CRAFT_ID='' or p_CRAFT_ID=0 or a.CRAFT_ID = p_CRAFT_ID)
                        and (p_VALIDHOURS is null or p_VALIDHOURS='' or p_VALIDHOURS=0 or a.VALIDHOURS = p_VALIDHOURS)
                        and (p_CRAFT_TYPE is null or p_CRAFT_TYPE='' or UPPER(a.CRAFT_TYPE) like UPPER('%'||p_CRAFT_TYPE||'%' ))
                        --and (p_DATE_OLD is null or p_DATE_OLD='' or to_date(DATE_OLD) = to_date(p_DATE_OLD) )

                        and (p_VIA is null or p_VIA='' or UPPER(a.VIA) like UPPER('%'||p_VIA||'%' ))
                        and (p_OPER_ID is null or p_OPER_ID='' or a.OPER_ID like '%'||p_OPER_ID||'%' )
                        and (p_CODE is null or p_CODE='' or a.CODE like '%'||p_CODE||'%' )
                        and (p_PERMNBR is null or p_PERMNBR='' or UPPER(a.PERMNBR) like '%'|| UPPER(p_PERMNBR)||'%' )
                        and (p_FROM_AIRP is null or p_FROM_AIRP='' or UPPER(TRIM(a.FROM_AIRP)) LIKE '%' || UPPER(TRIM(p_FROM_AIRP)) || '%')
                        and (p_To_AIRP is null or p_To_AIRP='' or UPPER(TRIM(a.TO_AIRP)) LIKE '%' || UPPER(TRIM(p_TO_AIRP)) || '%')
                        --and (FLIGHTDATE = to_date('18-04-2018','dd-mm-yyyy' ))
                        and (p_FLIGHTDATE is null or p_FLIGHTDATE='' or a.FLIGHTDATE = p_FLIGHTDATE )
                        and (p_ETA is null or p_ETA='' or compareHour(a.ETA) between compareHour(p_KHUNGGIO1) and compareHour(p_KHUNGGIO2))
                        and (p_ETA is null or p_ETA='' or UPPER(TRIM(p_ETA)) = 'ETA' or UPPER(a.ETA) LIKE '%' || UPPER(TRIM(p_ETA)) || '%')
                        and (p_ETD is null or p_ETD ='' or compareHour(a.ETD) between compareHour(p_KHUNGGIO1) and compareHour(p_KHUNGGIO2))
                        and (p_ETD is null or p_ETD ='' or UPPER(TRIM(p_ETD)) = 'ETD' or UPPER(a.ETD) LIKE '%' || UPPER(TRIM(p_ETD)) || '%')
                        and (p_PTD is null or p_PTD='' or UPPER(a.EOBT) LIKE '%' || UPPER(TRIM(p_PTD)) || '%')
                        and (p_ATD is null or p_ATD='' or compareHour(a.ATD) between compareHour(p_KHUNGGIO1) and compareHour(p_KHUNGGIO2))
                        and (p_ATD is null or p_ATD='' or UPPER(TRIM(p_ATD)) = 'ATD' or UPPER(a.ATD) LIKE '%' || UPPER(TRIM(p_ATD)) || '%')
                        and (p_ATA is null or p_ATA='' or compareHour(a.ATA) between compareHour(p_KHUNGGIO1) and compareHour(p_KHUNGGIO2))
                        and (p_ATA is null or p_ATA='' or UPPER(TRIM(p_ATA)) = 'ATA' or UPPER(a.ATA) LIKE '%' || UPPER(TRIM(p_ATA)) || '%')
                        and (p_LETTER_TYPE is null or p_LETTER_TYPE=''  or a.LETTER_TYPE = p_LETTER_TYPE)
                        and (p_ROUTE is null or p_ROUTE=''  or  regexp_like (UPPER(ROUTE),UPPER(p_ROUTE)))
                        and (p_ROUTE_TT is null or p_ROUTE_TT=''  or  regexp_like (UPPER(ROUTE_TT),UPPER(p_ROUTE_TT)))
                        --and ((a.FROM_AIRP NOT like 'VV%') or (a.TO_AIRP NOT like 'VV%')) 
                        and (UPPER(a.OPER_ID) NOT IN ('BAV','HVN','VJC','PIC','VFC','HAI','SPQ', 'VAG','VNC', 'VNB', 'VNA'))
                                                
                        --and (ROUTE IS NOT NULL)
                        --and (ROUTE_TT IS NOT NULL)
                        --and isaccess=1
                        --and T_DAY_FLIGHTS.STATUS IN (3)
                        --and  hasperm=1
                            order by a.DateUpdate DESC                             
                    )g )d
                left join M_CRAFT_TYPE c on d.Craft_ID = c.CRAFT_ID  
                --left join T_DAY_FLIGHTS t on d.FLIGHT_ID = t.FLIGHT_ID 
            )
                where rnum between p_RowStart and p_RowFinish
                    order by DateUpdate DESC ;

                END IF;


                 
                   
            --Day la ALL
            ELSE
                IF (p_STT='0') then                  
                     select Count(*) into rnumber
                    
                    --(select T_DAY_FLIGHTS.VIA from T_DAY_FLIGHTS where T_DAY_FLIGHTS.FLIGHT_ID = a.FLIGHT_ID) VIAGOC,
                    --m.LETTER_TYPE 
                    from T_DAY_FLIGHTS_GOINGON a
                        --left join T_REALPLAN_LETTER m on  m.flight_id_cus = a.id and m.isselect =1
                        where (p_FLIGHTNBR is null or p_FLIGHTNBR='' or UPPER(a.FLIGHTNBR) like '%'||UPPER(p_FLIGHTNBR)||'%' )
                       -- and (p_STATUS is null or p_STATUS='' or p_STATUS='0' or UPPER(STATUS) like UPPER('%'||p_STATUS||'%') )
                     --   and (p_STT is null or p_STT='' or UPPER(STT) like UPPER('%'||p_STT||'%' ))
                        and (
                            p_STT = CASE
                                WHEN a.FLIGHT_ID IS NOT NULL
                                 AND (
                                        NVL(UPPER(TRIM(a.LETTER_TYPE)), '#') = 'CNL'
                                     OR UPPER(NVL(a.REMARK, '#')) LIKE '%CNL%'
                                     OR (
                                            NVL(UPPER(TRIM(a.FROM_AIRP)), '#') LIKE 'VV%'
                                        AND NVL(UPPER(TRIM(a.TO_AIRP)), '#') LIKE 'VV%'
                                        AND TRIM(a.ATD) IS NOT NULL
                                        AND TRIM(a.ATA) IS NOT NULL
                                     )
                                     OR (
                                            NVL(UPPER(TRIM(a.PERMTYPE)), '#') = 'LD'
                                        AND NVL(UPPER(TRIM(a.FROM_AIRP)), '#') LIKE 'VV%'
                                        AND TRIM(a.TO_AIRP) IS NOT NULL
                                        AND UPPER(TRIM(a.TO_AIRP)) NOT LIKE 'VV%'
                                        AND TRIM(a.ATD) IS NOT NULL
                                     )
                                     OR (
                                            NVL(UPPER(TRIM(a.PERMTYPE)), '#') = 'LD'
                                        AND TRIM(a.FROM_AIRP) IS NOT NULL
                                        AND UPPER(TRIM(a.FROM_AIRP)) NOT LIKE 'VV%'
                                        AND NVL(UPPER(TRIM(a.TO_AIRP)), '#') LIKE 'VV%'
                                        AND TRIM(a.ATA) IS NOT NULL
                                     )
                                 )
                                THEN 1
                                ELSE 0
                            END
                        )
                        and (p_PERMTYPE is null or p_PERMTYPE='' or UPPER(a.PERMTYPE) = UPPER(p_PERMTYPE))
                        and (p_PURPOSE is null or p_PURPOSE='' or UPPER(a.PURPOSE) like UPPER('%'||p_PURPOSE||'%' ))
                        and (p_TO_AIRP is null or p_TO_AIRP='' or UPPER(TRIM(a.TO_AIRP)) LIKE '%' || UPPER(TRIM(p_TO_AIRP)) || '%')
                        and (p_PLAN_STATUS is null or p_PLAN_STATUS='' or a.PLAN_STATUS like '%'||p_PLAN_STATUS||'%' )
                        and (p_DOF is null or p_DOF='' or to_date(a.dof) = to_date(p_DOF) )
                        and (p_REGISTRATION is null or p_REGISTRATION='' or UPPER(a.REGISTRATION) like UPPER('%'||p_REGISTRATION||'%') )
                        and (p_REMARK is null or p_REMARK='' or UPPER(a.REMARK) like UPPER('%'||p_REMARK||'%') )
                        and (p_NBR is null or p_NBR='' or UPPER(a.NBR) like UPPER('%'||p_NBR||'%' ))
                        and (p_CRAFT_ID is null or p_CRAFT_ID='' or p_CRAFT_ID=0 or a.CRAFT_ID = p_CRAFT_ID)
                        and (p_VALIDHOURS is null or p_VALIDHOURS='' or p_VALIDHOURS=0 or a.VALIDHOURS = p_VALIDHOURS)
                        and (p_CRAFT_TYPE is null or p_CRAFT_TYPE='' or UPPER(a.CRAFT_TYPE) like UPPER('%'||p_CRAFT_TYPE||'%' ))
                        --and (p_DATE_OLD is null or p_DATE_OLD='' or to_date(DATE_OLD) = to_date(p_DATE_OLD) )

                        and (p_VIA is null or p_VIA='' or UPPER(a.VIA) like UPPER('%'||p_VIA||'%' ))
                        and (p_OPER_ID is null or p_OPER_ID='' or a.OPER_ID like '%'||p_OPER_ID||'%' )
                        and (p_CODE is null or p_CODE='' or a.CODE like '%'||p_CODE||'%' )
                        and (p_PERMNBR is null or p_PERMNBR='' or UPPER(a.PERMNBR) like '%'|| UPPER(p_PERMNBR)||'%' )
                        and (p_FROM_AIRP is null or p_FROM_AIRP='' or UPPER(TRIM(a.FROM_AIRP)) LIKE '%' || UPPER(TRIM(p_FROM_AIRP)) || '%')
                        and (p_To_AIRP is null or p_To_AIRP='' or UPPER(TRIM(a.TO_AIRP)) LIKE '%' || UPPER(TRIM(p_TO_AIRP)) || '%')
                        --and (FLIGHTDATE = to_date('18-04-2018','dd-mm-yyyy' ))
                        --AND to_date(p_FLIGHTDATE, 'dd-mm-yyyy') = to_date( FLIGHTDATE,'dd-mm-yyyy')
                        --and to_char(a.FLIGHTDATE,'dd/mm/yyyy')='26/05/2020'
                        and (p_FLIGHTDATE is null or p_FLIGHTDATE='' or a.FLIGHTDATE = p_FLIGHTDATE )
                        and (p_ETA is null or p_ETA='' or compareHour(a.ETA) between compareHour(p_KHUNGGIO1) and compareHour(p_KHUNGGIO2))
                        and (p_ETA is null or p_ETA='' or UPPER(TRIM(p_ETA)) = 'ETA' or UPPER(a.ETA) LIKE '%' || UPPER(TRIM(p_ETA)) || '%')
                        and (p_ETD is null or p_ETD ='' or compareHour(a.ETD) between compareHour(p_KHUNGGIO1) and compareHour(p_KHUNGGIO2))
                        and (p_ETD is null or p_ETD ='' or UPPER(TRIM(p_ETD)) = 'ETD' or UPPER(a.ETD) LIKE '%' || UPPER(TRIM(p_ETD)) || '%')
                        and (p_PTD is null or p_PTD='' or UPPER(a.EOBT) LIKE '%' || UPPER(TRIM(p_PTD)) || '%')
                        and (p_ATD is null or p_ATD='' or compareHour(a.ATD) between compareHour(p_KHUNGGIO1) and compareHour(p_KHUNGGIO2))
                        and (p_ATD is null or p_ATD='' or UPPER(TRIM(p_ATD)) = 'ATD' or UPPER(a.ATD) LIKE '%' || UPPER(TRIM(p_ATD)) || '%')
                        and (p_ATA is null or p_ATA='' or compareHour(a.ATA) between compareHour(p_KHUNGGIO1) and compareHour(p_KHUNGGIO2))
                        and (p_ATA is null or p_ATA='' or UPPER(TRIM(p_ATA)) = 'ATA' or UPPER(a.ATA) LIKE '%' || UPPER(TRIM(p_ATA)) || '%')
                        and (p_LETTER_TYPE is null or p_LETTER_TYPE=''  or a.LETTER_TYPE = p_LETTER_TYPE)
                        and (p_ROUTE is null or p_ROUTE=''  or  regexp_like (UPPER(ROUTE),UPPER(p_ROUTE)))
                        and (p_ROUTE_TT is null or p_ROUTE_TT=''  or  regexp_like (UPPER(ROUTE_TT),UPPER(p_ROUTE_TT)))  
                        --AND ((OPER_ID IS NULL) OR (REGISTRATION IS NULL) OR (CRAFT_TYPE IS NULL)) 
                        --AND ((FROM_AIRP like 'VV%' AND ATD IS NULL)  OR (TO_AIRP like 'VV%' AND ATA IS NULL)) 
                        --AND (LETTER_TYPE <>'CNL')
                        --and  hasperm=1
                        
                        
                        
                            order by a.DateUpdate DESC;
            
            
            
                        open P_OUT_CURSOR for 
                       
                         select i.*   
                        from (
                        select d.*
                        ,c.MA as CRAFT_T
                        ,(select T_DAY_FLIGHTS.VIA from T_DAY_FLIGHTS where T_DAY_FLIGHTS.FLIGHT_ID = d.FLIGHT_ID) VIAGOC
                        --,d.Via VIAGOC
                            from (
                                select g.*,rnumber as SumRecord, rownum as rnum from(
                                select  a.*--,
                                
                                --,(select T_DAY_FLIGHTS.VIA from T_DAY_FLIGHTS where T_DAY_FLIGHTS.FLIGHT_ID = a.FLIGHT_ID) VIAGOC,
                                --m.LETTER_TYPE 
                                from T_DAY_FLIGHTS_GOINGON a
                                    --left join T_REALPLAN_LETTER m on  m.flight_id_cus = a.id and m.isselect =1
                        where (p_FLIGHTNBR is null or p_FLIGHTNBR='' or UPPER(a.FLIGHTNBR) like '%'||UPPER(p_FLIGHTNBR)||'%' )
                       -- and (p_STATUS is null or p_STATUS='' or p_STATUS='0' or UPPER(STATUS) like UPPER('%'||p_STATUS||'%') )
                     --   and (p_STT is null or p_STT='' or UPPER(STT) like UPPER('%'||p_STT||'%' ))
                        and (
                            p_STT = CASE
                                WHEN a.FLIGHT_ID IS NOT NULL
                                 AND (
                                        NVL(UPPER(TRIM(a.LETTER_TYPE)), '#') = 'CNL'
                                     OR UPPER(NVL(a.REMARK, '#')) LIKE '%CNL%'
                                     OR (
                                            NVL(UPPER(TRIM(a.FROM_AIRP)), '#') LIKE 'VV%'
                                        AND NVL(UPPER(TRIM(a.TO_AIRP)), '#') LIKE 'VV%'
                                        AND TRIM(a.ATD) IS NOT NULL
                                        AND TRIM(a.ATA) IS NOT NULL
                                     )
                                     OR (
                                            NVL(UPPER(TRIM(a.PERMTYPE)), '#') = 'LD'
                                        AND NVL(UPPER(TRIM(a.FROM_AIRP)), '#') LIKE 'VV%'
                                        AND TRIM(a.TO_AIRP) IS NOT NULL
                                        AND UPPER(TRIM(a.TO_AIRP)) NOT LIKE 'VV%'
                                        AND TRIM(a.ATD) IS NOT NULL
                                     )
                                     OR (
                                            NVL(UPPER(TRIM(a.PERMTYPE)), '#') = 'LD'
                                        AND TRIM(a.FROM_AIRP) IS NOT NULL
                                        AND UPPER(TRIM(a.FROM_AIRP)) NOT LIKE 'VV%'
                                        AND NVL(UPPER(TRIM(a.TO_AIRP)), '#') LIKE 'VV%'
                                        AND TRIM(a.ATA) IS NOT NULL
                                     )
                                 )
                                THEN 1
                                ELSE 0
                            END
                        )
                        and (p_PERMTYPE is null or p_PERMTYPE='' or UPPER(a.PERMTYPE) = UPPER(p_PERMTYPE))
                        and (p_PURPOSE is null or p_PURPOSE='' or UPPER(a.PURPOSE) like UPPER('%'||p_PURPOSE||'%' ))
                        and (p_TO_AIRP is null or p_TO_AIRP='' or UPPER(TRIM(a.TO_AIRP)) LIKE '%' || UPPER(TRIM(p_TO_AIRP)) || '%')
                        and (p_PLAN_STATUS is null or p_PLAN_STATUS='' or a.PLAN_STATUS like '%'||p_PLAN_STATUS||'%' )
                        and (p_DOF is null or p_DOF='' or to_date(a.dof) = to_date(p_DOF) )
                        and (p_REGISTRATION is null or p_REGISTRATION='' or UPPER(a.REGISTRATION) like UPPER('%'||p_REGISTRATION||'%') )
                        and (p_REMARK is null or p_REMARK='' or UPPER(a.REMARK) like UPPER('%'||p_REMARK||'%') )
                        and (p_NBR is null or p_NBR='' or UPPER(a.NBR) like UPPER('%'||p_NBR||'%' ))
                        and (p_CRAFT_ID is null or p_CRAFT_ID='' or p_CRAFT_ID=0 or a.CRAFT_ID = p_CRAFT_ID)
                        and (p_VALIDHOURS is null or p_VALIDHOURS='' or p_VALIDHOURS=0 or a.VALIDHOURS = p_VALIDHOURS)
                        and (p_CRAFT_TYPE is null or p_CRAFT_TYPE='' or UPPER(a.CRAFT_TYPE) like UPPER('%'||p_CRAFT_TYPE||'%' ))
                        --and (p_DATE_OLD is null or p_DATE_OLD='' or to_date(DATE_OLD) = to_date(p_DATE_OLD) )

                        and (p_VIA is null or p_VIA='' or UPPER(a.VIA) like UPPER('%'||p_VIA||'%' ))
                        and (p_OPER_ID is null or p_OPER_ID='' or a.OPER_ID like '%'||p_OPER_ID||'%' )
                        and (p_CODE is null or p_CODE='' or a.CODE like '%'||p_CODE||'%' )
                        and (p_PERMNBR is null or p_PERMNBR='' or UPPER(a.PERMNBR) like '%'|| UPPER(p_PERMNBR)||'%' )
                        and (p_FROM_AIRP is null or p_FROM_AIRP='' or UPPER(TRIM(a.FROM_AIRP)) LIKE '%' || UPPER(TRIM(p_FROM_AIRP)) || '%')
                        and (p_To_AIRP is null or p_To_AIRP='' or UPPER(TRIM(a.TO_AIRP)) LIKE '%' || UPPER(TRIM(p_TO_AIRP)) || '%')
                        --and (FLIGHTDATE = to_date('18-04-2018','dd-mm-yyyy' ))
                        --AND to_date(p_FLIGHTDATE, 'dd-mm-yyyy') = to_date( FLIGHTDATE,'dd-mm-yyyy')
                        --and to_char(a.FLIGHTDATE,'dd/mm/yyyy')='26/05/2020'
                        and (p_FLIGHTDATE is null or p_FLIGHTDATE='' or a.FLIGHTDATE = p_FLIGHTDATE )
                        and (p_ETA is null or p_ETA='' or compareHour(a.ETA) between compareHour(p_KHUNGGIO1) and compareHour(p_KHUNGGIO2))
                        and (p_ETA is null or p_ETA='' or UPPER(TRIM(p_ETA)) = 'ETA' or UPPER(a.ETA) LIKE '%' || UPPER(TRIM(p_ETA)) || '%')
                        and (p_ETD is null or p_ETD ='' or compareHour(a.ETD) between compareHour(p_KHUNGGIO1) and compareHour(p_KHUNGGIO2))
                        and (p_ETD is null or p_ETD ='' or UPPER(TRIM(p_ETD)) = 'ETD' or UPPER(a.ETD) LIKE '%' || UPPER(TRIM(p_ETD)) || '%')
                        and (p_PTD is null or p_PTD='' or UPPER(a.EOBT) LIKE '%' || UPPER(TRIM(p_PTD)) || '%')
                        and (p_ATD is null or p_ATD='' or compareHour(a.ATD) between compareHour(p_KHUNGGIO1) and compareHour(p_KHUNGGIO2))
                        and (p_ATD is null or p_ATD='' or UPPER(TRIM(p_ATD)) = 'ATD' or UPPER(a.ATD) LIKE '%' || UPPER(TRIM(p_ATD)) || '%')
                        and (p_ATA is null or p_ATA='' or compareHour(a.ATA) between compareHour(p_KHUNGGIO1) and compareHour(p_KHUNGGIO2))
                        and (p_ATA is null or p_ATA='' or UPPER(TRIM(p_ATA)) = 'ATA' or UPPER(a.ATA) LIKE '%' || UPPER(TRIM(p_ATA)) || '%')
                        and (p_LETTER_TYPE is null or p_LETTER_TYPE=''  or a.LETTER_TYPE = p_LETTER_TYPE)
                        and (p_ROUTE is null or p_ROUTE=''  or  regexp_like (UPPER(ROUTE),UPPER(p_ROUTE)))
                        and (p_ROUTE_TT is null or p_ROUTE_TT=''  or  regexp_like (UPPER(ROUTE_TT),UPPER(p_ROUTE_TT)))                        
                        --AND ((OPER_ID IS NULL) OR (REGISTRATION IS NULL) OR (CRAFT_TYPE IS NULL)) 
                        --AND ((FROM_AIRP like 'VV%' AND ATD IS NULL)  OR (TO_AIRP like 'VV%' AND ATA IS NULL)) 
                       -- AND (LETTER_TYPE <>'CNL')
                        --and  hasperm=1
                            order by a.DateUpdate DESC                           
                                )g )d
                            left join M_CRAFT_TYPE c on d.Craft_ID = c.CRAFT_ID  
                            --left join T_DAY_FLIGHTS t on d.FLIGHT_ID = t.FLIGHT_ID 
                        ) i
                            where rnum between p_RowStart and p_RowFinish
                                order by DateUpdate DESC ;
                ELSIF (p_STT='1') then

                     select Count(*) into rnumber
                    
                    --(select T_DAY_FLIGHTS.VIA from T_DAY_FLIGHTS where T_DAY_FLIGHTS.FLIGHT_ID = a.FLIGHT_ID) VIAGOC,
                    --m.LETTER_TYPE 
                    from T_DAY_FLIGHTS_GOINGON a
                        --left join T_REALPLAN_LETTER m on  m.flight_id_cus = a.id and m.isselect =1
                        where (p_FLIGHTNBR is null or p_FLIGHTNBR='' or UPPER(a.FLIGHTNBR) like '%'||UPPER(p_FLIGHTNBR)||'%' )
                       -- and (p_STATUS is null or p_STATUS='' or p_STATUS='0' or UPPER(STATUS) like UPPER('%'||p_STATUS||'%') )
                     --   and (p_STT is null or p_STT='' or UPPER(STT) like UPPER('%'||p_STT||'%' ))
                        and (
                            p_STT = CASE
                                WHEN a.FLIGHT_ID IS NOT NULL
                                 AND (
                                        NVL(UPPER(TRIM(a.LETTER_TYPE)), '#') = 'CNL'
                                     OR UPPER(NVL(a.REMARK, '#')) LIKE '%CNL%'
                                     OR (
                                            NVL(UPPER(TRIM(a.FROM_AIRP)), '#') LIKE 'VV%'
                                        AND NVL(UPPER(TRIM(a.TO_AIRP)), '#') LIKE 'VV%'
                                        AND TRIM(a.ATD) IS NOT NULL
                                        AND TRIM(a.ATA) IS NOT NULL
                                     )
                                     OR (
                                            NVL(UPPER(TRIM(a.PERMTYPE)), '#') = 'LD'
                                        AND NVL(UPPER(TRIM(a.FROM_AIRP)), '#') LIKE 'VV%'
                                        AND TRIM(a.TO_AIRP) IS NOT NULL
                                        AND UPPER(TRIM(a.TO_AIRP)) NOT LIKE 'VV%'
                                        AND TRIM(a.ATD) IS NOT NULL
                                     )
                                     OR (
                                            NVL(UPPER(TRIM(a.PERMTYPE)), '#') = 'LD'
                                        AND TRIM(a.FROM_AIRP) IS NOT NULL
                                        AND UPPER(TRIM(a.FROM_AIRP)) NOT LIKE 'VV%'
                                        AND NVL(UPPER(TRIM(a.TO_AIRP)), '#') LIKE 'VV%'
                                        AND TRIM(a.ATA) IS NOT NULL
                                     )
                                 )
                                THEN 1
                                ELSE 0
                            END
                        )
                        and (p_PERMTYPE is null or p_PERMTYPE='' or UPPER(a.PERMTYPE) = UPPER(p_PERMTYPE))
                        and (p_PURPOSE is null or p_PURPOSE='' or UPPER(a.PURPOSE) like UPPER('%'||p_PURPOSE||'%' ))
                        and (p_TO_AIRP is null or p_TO_AIRP='' or UPPER(TRIM(a.TO_AIRP)) LIKE '%' || UPPER(TRIM(p_TO_AIRP)) || '%')
                        and (p_PLAN_STATUS is null or p_PLAN_STATUS='' or a.PLAN_STATUS like '%'||p_PLAN_STATUS||'%' )
                        and (p_DOF is null or p_DOF='' or to_date(a.dof) = to_date(p_DOF) )
                        and (p_REGISTRATION is null or p_REGISTRATION='' or UPPER(a.REGISTRATION) like UPPER('%'||p_REGISTRATION||'%') )
                        and (p_REMARK is null or p_REMARK='' or UPPER(a.REMARK) like UPPER('%'||p_REMARK||'%') )
                        and (p_NBR is null or p_NBR='' or UPPER(a.NBR) like UPPER('%'||p_NBR||'%' ))
                        and (p_CRAFT_ID is null or p_CRAFT_ID='' or p_CRAFT_ID=0 or a.CRAFT_ID = p_CRAFT_ID)
                        and (p_VALIDHOURS is null or p_VALIDHOURS='' or p_VALIDHOURS=0 or a.VALIDHOURS = p_VALIDHOURS)
                        and (p_CRAFT_TYPE is null or p_CRAFT_TYPE='' or UPPER(a.CRAFT_TYPE) like UPPER('%'||p_CRAFT_TYPE||'%' ))
                        --and (p_DATE_OLD is null or p_DATE_OLD='' or to_date(DATE_OLD) = to_date(p_DATE_OLD) )

                        and (p_VIA is null or p_VIA='' or UPPER(a.VIA) like UPPER('%'||p_VIA||'%' ))
                        and (p_OPER_ID is null or p_OPER_ID='' or a.OPER_ID like '%'||p_OPER_ID||'%' )
                        and (p_CODE is null or p_CODE='' or a.CODE like '%'||p_CODE||'%' )
                        and (p_PERMNBR is null or p_PERMNBR='' or UPPER(a.PERMNBR) like '%'|| UPPER(p_PERMNBR)||'%' )
                        and (p_FROM_AIRP is null or p_FROM_AIRP='' or UPPER(TRIM(a.FROM_AIRP)) LIKE '%' || UPPER(TRIM(p_FROM_AIRP)) || '%')
                        and (p_To_AIRP is null or p_To_AIRP='' or UPPER(TRIM(a.TO_AIRP)) LIKE '%' || UPPER(TRIM(p_TO_AIRP)) || '%')
                        --and (FLIGHTDATE = to_date('18-04-2018','dd-mm-yyyy' ))
                        --AND to_date(p_FLIGHTDATE, 'dd-mm-yyyy') = to_date( FLIGHTDATE,'dd-mm-yyyy')
                        and (p_FLIGHTDATE is null or p_FLIGHTDATE='' or a.FLIGHTDATE = p_FLIGHTDATE )
                        and (p_ETA is null or p_ETA='' or compareHour(a.ETA) between compareHour(p_KHUNGGIO1) and compareHour(p_KHUNGGIO2))
                        and (p_ETA is null or p_ETA='' or UPPER(TRIM(p_ETA)) = 'ETA' or UPPER(a.ETA) LIKE '%' || UPPER(TRIM(p_ETA)) || '%')
                        and (p_ETD is null or p_ETD ='' or compareHour(a.ETD) between compareHour(p_KHUNGGIO1) and compareHour(p_KHUNGGIO2))
                        and (p_ETD is null or p_ETD ='' or UPPER(TRIM(p_ETD)) = 'ETD' or UPPER(a.ETD) LIKE '%' || UPPER(TRIM(p_ETD)) || '%')
                        and (p_PTD is null or p_PTD='' or UPPER(a.EOBT) LIKE '%' || UPPER(TRIM(p_PTD)) || '%')
                        and (p_ATD is null or p_ATD='' or compareHour(a.ATD) between compareHour(p_KHUNGGIO1) and compareHour(p_KHUNGGIO2))
                        and (p_ATD is null or p_ATD='' or UPPER(TRIM(p_ATD)) = 'ATD' or UPPER(a.ATD) LIKE '%' || UPPER(TRIM(p_ATD)) || '%')
                        and (p_ATA is null or p_ATA='' or compareHour(a.ATA) between compareHour(p_KHUNGGIO1) and compareHour(p_KHUNGGIO2))
                        and (p_ATA is null or p_ATA='' or UPPER(TRIM(p_ATA)) = 'ATA' or UPPER(a.ATA) LIKE '%' || UPPER(TRIM(p_ATA)) || '%')
                        and (p_LETTER_TYPE is null or p_LETTER_TYPE=''  or a.LETTER_TYPE = p_LETTER_TYPE)
                        and (p_ROUTE is null or p_ROUTE=''  or  regexp_like (UPPER(ROUTE),UPPER(p_ROUTE)))
                        and (p_ROUTE_TT is null or p_ROUTE_TT=''  or  regexp_like (UPPER(ROUTE_TT),UPPER(p_ROUTE_TT)))                        
                        --and  hasperm=1
                            order by a.DateUpdate DESC ;
            
            
            
                    open P_OUT_CURSOR for 
                   
                     select i.*   
                    from (
                    select d.*
                    ,c.MA as CRAFT_T
                    ,(select T_DAY_FLIGHTS.VIA from T_DAY_FLIGHTS where T_DAY_FLIGHTS.FLIGHT_ID = d.FLIGHT_ID) VIAGOC
                    --,d.Via VIAGOC
                        from (
                            select g.*,rnumber as SumRecord, rownum as rnum from(
                            select  a.*--,
                            
                            --,(select T_DAY_FLIGHTS.VIA from T_DAY_FLIGHTS where T_DAY_FLIGHTS.FLIGHT_ID = a.FLIGHT_ID) VIAGOC,
                            --m.LETTER_TYPE 
                            from T_DAY_FLIGHTS_GOINGON a
                                --left join T_REALPLAN_LETTER m on  m.flight_id_cus = a.id and m.isselect =1
                                where (p_FLIGHTNBR is null or p_FLIGHTNBR='' or UPPER(a.FLIGHTNBR) like '%'||UPPER(p_FLIGHTNBR)||'%' )
                               -- and (p_STATUS is null or p_STATUS='' or p_STATUS='0' or UPPER(STATUS) like UPPER('%'||p_STATUS||'%') )
                             --   and (p_STT is null or p_STT='' or UPPER(STT) like UPPER('%'||p_STT||'%' ))
                                and (
                                    p_STT = CASE
                                        WHEN a.FLIGHT_ID IS NOT NULL
                                         AND (
                                                NVL(UPPER(TRIM(a.LETTER_TYPE)), '#') = 'CNL'
                                             OR UPPER(NVL(a.REMARK, '#')) LIKE '%CNL%'
                                             OR (
                                                    NVL(UPPER(TRIM(a.FROM_AIRP)), '#') LIKE 'VV%'
                                                AND NVL(UPPER(TRIM(a.TO_AIRP)), '#') LIKE 'VV%'
                                                AND TRIM(a.ATD) IS NOT NULL
                                                AND TRIM(a.ATA) IS NOT NULL
                                             )
                                             OR (
                                                    NVL(UPPER(TRIM(a.PERMTYPE)), '#') = 'LD'
                                                AND NVL(UPPER(TRIM(a.FROM_AIRP)), '#') LIKE 'VV%'
                                                AND TRIM(a.TO_AIRP) IS NOT NULL
                                                AND UPPER(TRIM(a.TO_AIRP)) NOT LIKE 'VV%'
                                                AND TRIM(a.ATD) IS NOT NULL
                                             )
                                             OR (
                                                    NVL(UPPER(TRIM(a.PERMTYPE)), '#') = 'LD'
                                                AND TRIM(a.FROM_AIRP) IS NOT NULL
                                                AND UPPER(TRIM(a.FROM_AIRP)) NOT LIKE 'VV%'
                                                AND NVL(UPPER(TRIM(a.TO_AIRP)), '#') LIKE 'VV%'
                                                AND TRIM(a.ATA) IS NOT NULL
                                             )
                                         )
                                        THEN 1
                                        ELSE 0
                                    END
                                )
                                and (p_PERMTYPE is null or p_PERMTYPE='' or UPPER(a.PERMTYPE) = UPPER(p_PERMTYPE))
                                and (p_PURPOSE is null or p_PURPOSE='' or UPPER(a.PURPOSE) like UPPER('%'||p_PURPOSE||'%' ))
                                and (p_TO_AIRP is null or p_TO_AIRP='' or UPPER(TRIM(a.TO_AIRP)) LIKE '%' || UPPER(TRIM(p_TO_AIRP)) || '%')
                                and (p_PLAN_STATUS is null or p_PLAN_STATUS='' or a.PLAN_STATUS like '%'||p_PLAN_STATUS||'%' )
                                and (p_DOF is null or p_DOF='' or to_date(a.dof) = to_date(p_DOF) )
                                and (p_REGISTRATION is null or p_REGISTRATION='' or UPPER(a.REGISTRATION) like UPPER('%'||p_REGISTRATION||'%') )
                                and (p_REMARK is null or p_REMARK='' or UPPER(a.REMARK) like UPPER('%'||p_REMARK||'%') )
                                and (p_NBR is null or p_NBR='' or UPPER(a.NBR) like UPPER('%'||p_NBR||'%' ))
                                and (p_CRAFT_ID is null or p_CRAFT_ID='' or p_CRAFT_ID=0 or a.CRAFT_ID = p_CRAFT_ID)
                                and (p_VALIDHOURS is null or p_VALIDHOURS='' or p_VALIDHOURS=0 or a.VALIDHOURS = p_VALIDHOURS)
                                and (p_CRAFT_TYPE is null or p_CRAFT_TYPE='' or UPPER(a.CRAFT_TYPE) like UPPER('%'||p_CRAFT_TYPE||'%' ))
                                --and (p_DATE_OLD is null or p_DATE_OLD='' or to_date(DATE_OLD) = to_date(p_DATE_OLD) )
        
                                and (p_VIA is null or p_VIA='' or UPPER(a.VIA) like UPPER('%'||p_VIA||'%' ))
                                and (p_OPER_ID is null or p_OPER_ID='' or a.OPER_ID like '%'||p_OPER_ID||'%' )
                                and (p_CODE is null or p_CODE='' or a.CODE like '%'||p_CODE||'%' )
                                and (p_PERMNBR is null or p_PERMNBR='' or UPPER(a.PERMNBR) like '%'|| UPPER(p_PERMNBR)||'%' )
                                and (p_FROM_AIRP is null or p_FROM_AIRP='' or UPPER(TRIM(a.FROM_AIRP)) LIKE '%' || UPPER(TRIM(p_FROM_AIRP)) || '%')
                                and (p_To_AIRP is null or p_To_AIRP='' or UPPER(TRIM(a.TO_AIRP)) LIKE '%' || UPPER(TRIM(p_TO_AIRP)) || '%')
                                --and (FLIGHTDATE = to_date('18-04-2018','dd-mm-yyyy' ))
                                -- AND to_date(p_FLIGHTDATE, 'dd-mm-yyyy') = to_date( FLIGHTDATE,'dd-mm-yyyy')
                                and (p_FLIGHTDATE is null or p_FLIGHTDATE='' or a.FLIGHTDATE = p_FLIGHTDATE )
                                and (p_ETA is null or p_ETA='' or compareHour(a.ETA) between compareHour(p_KHUNGGIO1) and compareHour(p_KHUNGGIO2))
                                and (p_ETA is null or p_ETA='' or UPPER(TRIM(p_ETA)) = 'ETA' or UPPER(a.ETA) LIKE '%' || UPPER(TRIM(p_ETA)) || '%')
                                and (p_ETD is null or p_ETD ='' or compareHour(a.ETD) between compareHour(p_KHUNGGIO1) and compareHour(p_KHUNGGIO2))
                                and (p_ETD is null or p_ETD ='' or UPPER(TRIM(p_ETD)) = 'ETD' or UPPER(a.ETD) LIKE '%' || UPPER(TRIM(p_ETD)) || '%')
                                and (p_PTD is null or p_PTD='' or UPPER(a.EOBT) LIKE '%' || UPPER(TRIM(p_PTD)) || '%')
                                and (p_ATD is null or p_ATD='' or compareHour(a.ATD) between compareHour(p_KHUNGGIO1) and compareHour(p_KHUNGGIO2))
                                and (p_ATD is null or p_ATD='' or UPPER(TRIM(p_ATD)) = 'ATD' or UPPER(a.ATD) LIKE '%' || UPPER(TRIM(p_ATD)) || '%')
                                and (p_ATA is null or p_ATA='' or compareHour(a.ATA) between compareHour(p_KHUNGGIO1) and compareHour(p_KHUNGGIO2))
                                and (p_ATA is null or p_ATA='' or UPPER(TRIM(p_ATA)) = 'ATA' or UPPER(a.ATA) LIKE '%' || UPPER(TRIM(p_ATA)) || '%')
                                and (p_LETTER_TYPE is null or p_LETTER_TYPE=''  or a.LETTER_TYPE = p_LETTER_TYPE)
                                and (p_ROUTE is null or p_ROUTE=''  or  regexp_like (UPPER(ROUTE),UPPER(p_ROUTE)))
                                and (p_ROUTE_TT is null or p_ROUTE_TT=''  or  regexp_like (UPPER(ROUTE_TT),UPPER(p_ROUTE_TT)))
                               -- and (a.FROM_AIRP like 'VV%' or a.TO_AIRP like 'VV%')
                                --and (ROUTE IS NOT NULL)
                                --and (ROUTE_TT IS NOT NULL)
                                --and isaccess=1
                                --and T_DAY_FLIGHTS.STATUS IN (3)
                                 --and  hasperm=1
                                    order by a.DateUpdate DESC                            
                            )g )d
                        left join M_CRAFT_TYPE c on d.Craft_ID = c.CRAFT_ID  
                        --left join T_DAY_FLIGHTS t on d.FLIGHT_ID = t.FLIGHT_ID 
                    ) i
                        where rnum between p_RowStart and p_RowFinish
                            order by ETD ASC ;
                            
                

                ELSE
                    select Count(*) into rnumber
                    
                    --(select T_DAY_FLIGHTS.VIA from T_DAY_FLIGHTS where T_DAY_FLIGHTS.FLIGHT_ID = a.FLIGHT_ID) VIAGOC,
                    --m.LETTER_TYPE 
                    from T_DAY_FLIGHTS_GOINGON a
                        --left join T_REALPLAN_LETTER m on  m.flight_id_cus = a.id and m.isselect =1
                        where (p_FLIGHTNBR is null or p_FLIGHTNBR='' or UPPER(a.FLIGHTNBR) like '%'||UPPER(p_FLIGHTNBR)||'%' )
                       -- and (p_STATUS is null or p_STATUS='' or p_STATUS='0' or UPPER(STATUS) like UPPER('%'||p_STATUS||'%') )
                     --   and (p_STT is null or p_STT='' or UPPER(STT) like UPPER('%'||p_STT||'%' ))
                        --and (p_STT is null or p_STT='' or MOVEFINISH in(0,1) and a.MOVEFINISH like '%'||UPPER(p_STT)||'%')
                        and (p_PERMTYPE is null or p_PERMTYPE='' or UPPER(a.PERMTYPE) = UPPER(p_PERMTYPE))
                        and (p_PURPOSE is null or p_PURPOSE='' or UPPER(a.PURPOSE) like UPPER('%'||p_PURPOSE||'%' ))
                        and (p_TO_AIRP is null or p_TO_AIRP='' or UPPER(TRIM(a.TO_AIRP)) LIKE '%' || UPPER(TRIM(p_TO_AIRP)) || '%')
                        and (p_PLAN_STATUS is null or p_PLAN_STATUS='' or a.PLAN_STATUS like '%'||p_PLAN_STATUS||'%' )
                        and (p_DOF is null or p_DOF='' or to_date(a.dof) = to_date(p_DOF) )
                        and (p_REGISTRATION is null or p_REGISTRATION='' or UPPER(a.REGISTRATION) like UPPER('%'||p_REGISTRATION||'%') )
                        and (p_REMARK is null or p_REMARK='' or UPPER(a.REMARK) like UPPER('%'||p_REMARK||'%') )
                        and (p_NBR is null or p_NBR='' or UPPER(a.NBR) like UPPER('%'||p_NBR||'%' ))
                        and (p_CRAFT_ID is null or p_CRAFT_ID='' or p_CRAFT_ID=0 or a.CRAFT_ID = p_CRAFT_ID)
                        and (p_VALIDHOURS is null or p_VALIDHOURS='' or p_VALIDHOURS=0 or a.VALIDHOURS = p_VALIDHOURS)
                        and (p_CRAFT_TYPE is null or p_CRAFT_TYPE='' or UPPER(a.CRAFT_TYPE) like UPPER('%'||p_CRAFT_TYPE||'%' ))
                        --and (p_DATE_OLD is null or p_DATE_OLD='' or to_date(DATE_OLD) = to_date(p_DATE_OLD) )

                        and (p_VIA is null or p_VIA='' or UPPER(a.VIA) like UPPER('%'||p_VIA||'%' ))
                        and (p_OPER_ID is null or p_OPER_ID='' or a.OPER_ID like '%'||p_OPER_ID||'%' )
                        and (p_CODE is null or p_CODE='' or a.CODE like '%'||p_CODE||'%' )
                        and (p_PERMNBR is null or p_PERMNBR='' or UPPER(a.PERMNBR) like '%'|| UPPER(p_PERMNBR)||'%' )
                        and (p_FROM_AIRP is null or p_FROM_AIRP='' or UPPER(TRIM(a.FROM_AIRP)) LIKE '%' || UPPER(TRIM(p_FROM_AIRP)) || '%')
                        and (p_To_AIRP is null or p_To_AIRP='' or UPPER(TRIM(a.TO_AIRP)) LIKE '%' || UPPER(TRIM(p_TO_AIRP)) || '%')
                        --and (FLIGHTDATE = to_date('18-04-2018','dd-mm-yyyy' ))
                        -- AND to_date(p_FLIGHTDATE, 'dd-mm-yyyy') = to_date( FLIGHTDATE,'dd-mm-yyyy')
                        and (p_FLIGHTDATE is null or p_FLIGHTDATE='' or a.FLIGHTDATE = p_FLIGHTDATE )
                        and (p_ETA is null or p_ETA='' or compareHour(a.ETA) between compareHour(p_KHUNGGIO1) and compareHour(p_KHUNGGIO2))
                        and (p_ETA is null or p_ETA='' or UPPER(TRIM(p_ETA)) = 'ETA' or UPPER(a.ETA) LIKE '%' || UPPER(TRIM(p_ETA)) || '%')
                        and (p_ETD is null or p_ETD ='' or compareHour(a.ETD) between compareHour(p_KHUNGGIO1) and compareHour(p_KHUNGGIO2))
                        and (p_ETD is null or p_ETD ='' or UPPER(TRIM(p_ETD)) = 'ETD' or UPPER(a.ETD) LIKE '%' || UPPER(TRIM(p_ETD)) || '%')
                        and (p_PTD is null or p_PTD='' or UPPER(a.EOBT) LIKE '%' || UPPER(TRIM(p_PTD)) || '%')
                        and (p_ATD is null or p_ATD='' or compareHour(a.ATD) between compareHour(p_KHUNGGIO1) and compareHour(p_KHUNGGIO2))
                        and (p_ATD is null or p_ATD='' or UPPER(TRIM(p_ATD)) = 'ATD' or UPPER(a.ATD) LIKE '%' || UPPER(TRIM(p_ATD)) || '%')
                        and (p_ATA is null or p_ATA='' or compareHour(a.ATA) between compareHour(p_KHUNGGIO1) and compareHour(p_KHUNGGIO2))
                        and (p_ATA is null or p_ATA='' or UPPER(TRIM(p_ATA)) = 'ATA' or UPPER(a.ATA) LIKE '%' || UPPER(TRIM(p_ATA)) || '%')
                        and (p_LETTER_TYPE is null or p_LETTER_TYPE=''  or a.LETTER_TYPE = p_LETTER_TYPE)
                        and (p_ROUTE is null or p_ROUTE=''  or  regexp_like (UPPER(ROUTE),UPPER(p_ROUTE)))
                        and (p_ROUTE_TT is null or p_ROUTE_TT=''  or  regexp_like (UPPER(ROUTE_TT),UPPER(p_ROUTE_TT)))                        
                        --and  hasperm=1
                        /*
                        and  
                         NOT EXISTS (
          SELECT 1 FROM t_flightcancel B WHERE 
          b.FLIGHTDATE =  to_char(a.FLIGHTDATE,'DD-Mon-YY') 
          --B.FLIGHTDATE = A.FLIGHTDATE 
          and B.Callsign=a.FLIGHTNBR
          and B.From_airp = a.FROM_AIRP and B.to_airp = a.TO_AIRP)*/
                            order by a.DateUpdate DESC ;
            
                        
            
                  --  insert into t_log values('GetDaylyFlight_GetAll','rnumber',rnumber);commit;
                    open P_OUT_CURSOR for 
                   
                     select i.*   
                    from (
                    select d.*
                    ,c.MA as CRAFT_T
                    ,(select T_DAY_FLIGHTS.VIA from T_DAY_FLIGHTS where T_DAY_FLIGHTS.FLIGHT_ID = d.FLIGHT_ID) VIAGOC
                    --,d.Via VIAGOC
                        from (
                            select g.*,rnumber as SumRecord, rownum as rnum from(
                            select  a.*--,
                            
                            --,(select T_DAY_FLIGHTS.VIA from T_DAY_FLIGHTS where T_DAY_FLIGHTS.FLIGHT_ID = a.FLIGHT_ID) VIAGOC,
                            --m.LETTER_TYPE 
                            from T_DAY_FLIGHTS_GOINGON a
                                --left join T_REALPLAN_LETTER m on  m.flight_id_cus = a.id and m.isselect =1
                                where (p_FLIGHTNBR is null or p_FLIGHTNBR='' or UPPER(a.FLIGHTNBR) like '%'||UPPER(p_FLIGHTNBR)||'%' )
                               -- and (p_STATUS is null or p_STATUS='' or p_STATUS='0' or UPPER(STATUS) like UPPER('%'||p_STATUS||'%') )
                             --   and (p_STT is null or p_STT='' or UPPER(STT) like UPPER('%'||p_STT||'%' ))
                                --and (p_STT is null or p_STT='' or MOVEFINISH in(0,1) and a.MOVEFINISH like '%'||UPPER(p_STT)||'%')
                                and (p_PERMTYPE is null or p_PERMTYPE='' or UPPER(a.PERMTYPE) = UPPER(p_PERMTYPE))
                                and (p_PURPOSE is null or p_PURPOSE='' or UPPER(a.PURPOSE) like UPPER('%'||p_PURPOSE||'%' ))
                                and (p_TO_AIRP is null or p_TO_AIRP='' or UPPER(TRIM(a.TO_AIRP)) LIKE '%' || UPPER(TRIM(p_TO_AIRP)) || '%')
                                and (p_PLAN_STATUS is null or p_PLAN_STATUS='' or a.PLAN_STATUS like '%'||p_PLAN_STATUS||'%' )
                                and (p_DOF is null or p_DOF='' or to_date(a.dof) = to_date(p_DOF) )
                                and (p_REGISTRATION is null or p_REGISTRATION='' or UPPER(a.REGISTRATION) like UPPER('%'||p_REGISTRATION||'%') )
                                and (p_REMARK is null or p_REMARK='' or UPPER(a.REMARK) like UPPER('%'||p_REMARK||'%') )
                                and (p_NBR is null or p_NBR='' or UPPER(a.NBR) like UPPER('%'||p_NBR||'%' ))
                                and (p_CRAFT_ID is null or p_CRAFT_ID='' or p_CRAFT_ID=0 or a.CRAFT_ID = p_CRAFT_ID)
                                and (p_VALIDHOURS is null or p_VALIDHOURS='' or p_VALIDHOURS=0 or a.VALIDHOURS = p_VALIDHOURS)
                                and (p_CRAFT_TYPE is null or p_CRAFT_TYPE='' or UPPER(a.CRAFT_TYPE) like UPPER('%'||p_CRAFT_TYPE||'%' ))
                                --and (p_DATE_OLD is null or p_DATE_OLD='' or to_date(DATE_OLD) = to_date(p_DATE_OLD) )
        
                                and (p_VIA is null or p_VIA='' or UPPER(a.VIA) like UPPER('%'||p_VIA||'%' ))
                                and (p_OPER_ID is null or p_OPER_ID='' or a.OPER_ID like '%'||p_OPER_ID||'%' )
                                and (p_CODE is null or p_CODE='' or a.CODE like '%'||p_CODE||'%' )
                                and (p_PERMNBR is null or p_PERMNBR='' or UPPER(a.PERMNBR) like '%'|| UPPER(p_PERMNBR)||'%' )
                                and (p_FROM_AIRP is null or p_FROM_AIRP='' or UPPER(TRIM(a.FROM_AIRP)) LIKE '%' || UPPER(TRIM(p_FROM_AIRP)) || '%')
                                and (p_To_AIRP is null or p_To_AIRP='' or UPPER(TRIM(a.TO_AIRP)) LIKE '%' || UPPER(TRIM(p_TO_AIRP)) || '%')
                                --and (FLIGHTDATE = to_date('18-04-2018','dd-mm-yyyy' ))
                                -- AND to_date(p_FLIGHTDATE, 'dd-mm-yyyy') = to_date( FLIGHTDATE,'dd-mm-yyyy')
                                and (p_FLIGHTDATE is null or p_FLIGHTDATE='' or a.FLIGHTDATE = p_FLIGHTDATE )
                                and (p_ETA is null or p_ETA='' or compareHour(a.ETA) between compareHour(p_KHUNGGIO1) and compareHour(p_KHUNGGIO2))
                                and (p_ETA is null or p_ETA='' or UPPER(TRIM(p_ETA)) = 'ETA' or UPPER(a.ETA) LIKE '%' || UPPER(TRIM(p_ETA)) || '%')
                                and (p_ETD is null or p_ETD ='' or compareHour(a.ETD) between compareHour(p_KHUNGGIO1) and compareHour(p_KHUNGGIO2))
                                and (p_ETD is null or p_ETD ='' or UPPER(TRIM(p_ETD)) = 'ETD' or UPPER(a.ETD) LIKE '%' || UPPER(TRIM(p_ETD)) || '%')
                                and (p_PTD is null or p_PTD='' or UPPER(a.EOBT) LIKE '%' || UPPER(TRIM(p_PTD)) || '%')
                                and (p_ATD is null or p_ATD='' or compareHour(a.ATD) between compareHour(p_KHUNGGIO1) and compareHour(p_KHUNGGIO2))
                                and (p_ATD is null or p_ATD='' or UPPER(TRIM(p_ATD)) = 'ATD' or UPPER(a.ATD) LIKE '%' || UPPER(TRIM(p_ATD)) || '%')
                                and (p_ATA is null or p_ATA='' or compareHour(a.ATA) between compareHour(p_KHUNGGIO1) and compareHour(p_KHUNGGIO2))
                                and (p_ATA is null or p_ATA='' or UPPER(TRIM(p_ATA)) = 'ATA' or UPPER(a.ATA) LIKE '%' || UPPER(TRIM(p_ATA)) || '%')
                                and (p_LETTER_TYPE is null or p_LETTER_TYPE=''  or a.LETTER_TYPE = p_LETTER_TYPE)
                                and (p_ROUTE is null or p_ROUTE=''  or  regexp_like (UPPER(ROUTE),UPPER(p_ROUTE)))
                                and (p_ROUTE_TT is null or p_ROUTE_TT=''  or  regexp_like (UPPER(ROUTE_TT),UPPER(p_ROUTE_TT)))
                               -- and (a.FROM_AIRP like 'VV%' or a.TO_AIRP like 'VV%')
                                --and (ROUTE IS NOT NULL)
                                --and (ROUTE_TT IS NOT NULL)
                                --and isaccess=1
                                --and T_DAY_FLIGHTS.STATUS IN (3)
                                 --and  hasperm=1
                                    order by a.DateUpdate DESC ,FLIGHTNBR asc                           
                            )g )d
                        left join M_CRAFT_TYPE c on d.Craft_ID = c.CRAFT_ID  
                        --left join T_DAY_FLIGHTS t on d.FLIGHT_ID = t.FLIGHT_ID 
                        /*where 
                         NOT EXISTS (
          SELECT 1 FROM t_flightcancel B WHERE 
          b.FLIGHTDATE =  to_char(d.FLIGHTDATE,'DD-Mon-YY') 
          --B.FLIGHTDATE = A.FLIGHTDATE 
          and B.Callsign=d.FLIGHTNBR
          and B.From_airp = d.FROM_AIRP and B.to_airp = d.TO_AIRP)
          */
                    ) i
                        where rnum between p_RowStart and p_RowFinish
                            order by DateUpdate DESC, FLIGHTNBR asc;
                END IF;
                
                
            END IF;
            
            

        end GetDaylyFlight_GetAll;
