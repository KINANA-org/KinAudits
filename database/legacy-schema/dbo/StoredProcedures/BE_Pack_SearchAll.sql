






-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
Create PROCEDURE [dbo].[BE_Pack_SearchAll] 

@packSize bigint =-1,
@packUseId bigint = -1,
@packSizeUnitId bigint = -1,
@packTypeId bigint = -1--,
--@isActive bit = 1

AS
BEGIN
	SET NOCOUNT ON;
SELECT        packs.packId, packs.packSize, packs.sizeUnitId, packs.packUseId, packs.packTypeId, packs.roundedSize, packs.isActive, packs.remarks, packTypes.packTypeName, packUses.packUseName, 
                         packSizeUnits.sizeUnitName
FROM            packs INNER JOIN
                         packSizeUnits ON packs.sizeUnitId = packSizeUnits.sizeUnitId INNER JOIN
                         packTypes ON packs.packTypeId = packTypes.packTypeId INNER JOIN
                         packUses ON packs.packUseId = packUses.packUseId
						 WHERE
						(@packSize =-1 OR packs.packSize = @packSize)
						 AND(@packUseId =-1 OR packs.packUseId = @packUseId  )
						AND (@packSizeUnitId =-1 OR packs.sizeUnitId = @packSizeUnitId )
						AND (@packTypeId =-1 OR packs.packTypeId = @packTypeId )
						--and packs.isActive = @isActive
						order by packs.sizeUnitId,packs.packTypeId
End

GO

